import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../common/localization/app_localized.dart';
import '../debug/GenerateTestUserSig.dart';

export 'account_scope.dart';

enum AccountPage { login, profile, home }

/// One authentication request at a time, including writes from a revoked session.
class AppCoordinator extends ChangeNotifier {
  AppCoordinator(this.store, this.preferences, {this.testLogin}) {
    _events = store.loginEventStream.listen(_invalidateSession);
  }

  static const lastUserKey = 'LiveAPI.Login.LastUserID';
  final LoginStore store;
  final SharedPreferences preferences;
  final ({int sdkAppID, String Function(String) sign})? testLogin;
  late final StreamSubscription<LoginEvent> _events;
  final session = ValueNotifier<int>(0);
  AccountPage page = AccountPage.login;
  String userId = '';
  String Function(AppLocalizations)? error;
  bool _requestPending = false;
  bool get busy => _requestPending || _profileListener != null;
  bool _started = false;
  bool _cleanup = false;
  bool _disposed = false;
  Timer? _profileTimeout;
  VoidCallback? _profileListener;
  String get remembered => preferences.getString(lastUserKey)?.trim() ?? '';

  void start() {
    if (_started || _disposed) return;
    _started = true;
    if (remembered.isNotEmpty) login(remembered);
  }

  void rememberUserId(String input) {
    final id = input.trim();
    if (preferences.getString(lastUserKey) == id) return;
    if (id.isEmpty) {
      preferences.remove(lastUserKey);
    } else {
      preferences.setString(lastUserKey, id);
    }
  }

  bool _isCurrentSession(int generation) =>
      !_disposed && generation == session.value;

  // Session invalidation clears UI immediately, but never unlocks a pending SDK call.
  Future<void> _runAccountRequest(
    Future<void> Function(int sessionId) request,
  ) async {
    final sessionId = session.value;
    _requestPending = true;
    error = null;
    notifyListeners();
    try {
      await request(sessionId);
    } catch (_) {
      if (_isCurrentSession(sessionId)) error = (l) => l.commonError;
    } finally {
      _requestPending = false;
      if (!_disposed && _profileListener == null) notifyListeners();
    }
  }

  Future<bool> _logoutSdk(int sessionId) async {
    final result = await store.logout();
    if (!_isCurrentSession(sessionId)) return false;
    if (!result.isSuccess) {
      error = (l) =>
          l.loginLogOutFailed(result.errorCode, result.errorMessage ?? '');
      return false;
    }
    _cleanup = false;
    return true;
  }

  Future<void> login(String input) async {
    if (busy || page != AccountPage.login || _disposed) return;
    final id = input.trim();
    if (id.isEmpty || RegExp(r'[\s\p{Cc}\p{Cf}]', unicode: true).hasMatch(id)) {
      error = (l) => l.loginInvalidUserID;
      notifyListeners();
      return;
    }
    rememberUserId(id);
    final configured = testLogin == null
        ? GenerateTestUserSig.isConfigured
        : testLogin!.sdkAppID > 0;
    if (!configured) {
      error = (l) => l.loginConfigurationRequired;
      notifyListeners();
      return;
    }
    await _runAccountRequest((generation) async {
      if (_cleanup || store.loginState.loginStatus == LoginStatus.logined) {
        if (!await _logoutSdk(generation) || !_isCurrentSession(generation)) {
          return;
        }
      }
      final result = await store.login(
        sdkAppID: testLogin?.sdkAppID ?? GenerateTestUserSig.sdkAppID,
        userID: id,
        userSig: testLogin?.sign(id) ?? GenerateTestUserSig.genTestUserSig(id),
      );
      if (!_isCurrentSession(generation)) return;
      if (!result.isSuccess) {
        error = (l) =>
            l.loginFailed(result.errorCode, result.errorMessage ?? '');
        return;
      }
      _waitForProfile(id, generation);
    });
  }

  void _waitForProfile(String id, int generation) {
    // Only the SDK state propagation has a deadline. The login Future already completed.
    void checkLoginState() {
      if (!_isCurrentSession(generation) || _profileListener == null) return;
      final state = store.loginState;
      final profile = state.loginUserInfo;
      if (state.loginStatus != LoginStatus.logined ||
          profile == null ||
          profile.userID != id) {
        return;
      }
      _stopWaitingForProfile();
      userId = id;
      final complete =
          (profile.nickname ?? '').trim().isNotEmpty &&
          (profile.avatarURL ?? '').trim().isNotEmpty;
      page = complete ? AccountPage.home : AccountPage.profile;
      if (!_requestPending) notifyListeners();
    }

    _profileListener = checkLoginState;
    store.addListener(checkLoginState);
    _profileTimeout = Timer(const Duration(seconds: 20), () {
      _stopWaitingForProfile();
      _cleanup = true;
      error = (l) => l.loginProfileUnavailable;
      notifyListeners();
    });
    checkLoginState();
  }

  void _stopWaitingForProfile() {
    _profileTimeout?.cancel();
    if (_profileListener != null) store.removeListener(_profileListener!);
    _profileListener = null;
  }

  Future<void> saveProfile(UserProfile profile) async {
    if (_disposed ||
        busy ||
        page != AccountPage.profile ||
        profile.userID != userId) {
      return;
    }
    final state = store.loginState;
    if (state.loginStatus != LoginStatus.logined ||
        state.loginUserInfo?.userID != userId) {
      _invalidateSession(null);
      return;
    }
    await _runAccountRequest((generation) async {
      final result = await store.setSelfInfo(userInfo: profile);
      if (!_isCurrentSession(generation)) return;
      if (!result.isSuccess) {
        error = (l) =>
            l.profileSaveFailed(result.errorCode, result.errorMessage ?? '');
      } else if (store.loginState.loginUserInfo?.userID == userId &&
          store.loginState.loginStatus == LoginStatus.logined) {
        page = AccountPage.home;
      } else {
        _invalidateSession(null);
      }
    });
  }

  Future<void> logout() async {
    if (_disposed || busy || page != AccountPage.home) return;
    await _runAccountRequest((generation) async {
      if (await _logoutSdk(generation) && _isCurrentSession(generation)) {
        _returnToLogin();
      }
    });
  }

  void _invalidateSession(LoginEvent? event) {
    if (_disposed) return;
    _started = true;
    _cleanup = true;
    error = switch (event) {
      LoginEvent.kickedOffline => (l) => l.loginKickedOffline,
      LoginEvent.loginExpired => (l) => l.loginExpired,
      null => (l) => l.loginStateChanged,
    };
    _stopWaitingForProfile();
    _returnToLogin();
    notifyListeners();
  }

  void _returnToLogin() {
    session.value++; // Synchronously stop media before replacing the Navigator.
    userId = '';
    page = AccountPage.login;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopWaitingForProfile();
    _events.cancel();
    session.dispose();
    super.dispose();
  }
}
