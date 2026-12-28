import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_coordinator.dart';
import 'localization/app_localized.dart';

/// Handles platform and account lifetime only. Each example owns its SDK calls.
abstract class MediaPageState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  @visibleForTesting
  static AtomicLiveWidget Function(AtomicLiveViewType)? testView;

  // The SDK attaches a controller in initState. A new session needs a new key.
  AtomicLiveWidget createLiveView(AtomicLiveViewType type) =>
      testView?.call(type) ??
      AtomicLiveWidget(
        key: UniqueKey(),
        controller: AtomicLiveController.create(type),
      );

  static const _media = MethodChannel('live.example/media');
  static const _events = EventChannel('live.example/events');
  StreamSubscription<dynamic>? _platform;
  late final AppCoordinator account;
  late final ModalRoute<dynamic>? route;
  late AppLocalizations l;
  bool _started = false;
  bool active = true;
  bool _background = false;
  bool _interrupted = false;
  bool _awake = false;
  bool headphones = false;
  bool solidPanel = false;
  bool get foreground => active && !_background && !_interrupted;
  bool get resumed =>
      foreground &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get usesAudioFocus => false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    l = context.l;
    if (_started) return;
    _started = true;
    account = AccountScope.of(context);
    route = ModalRoute.of(context);
    route?.popped.then((_) => closeMedia());
    account.session.addListener(closeMedia);
    WidgetsBinding.instance.addObserver(this);
    _background = switch (WidgetsBinding.instance.lifecycleState) {
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => true,
      _ => false,
    };
    _platform = _events.receiveBroadcastStream().listen(_handleAudioRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!active) return;
      if (foreground && usesAudioFocus) {
        _media.invokeMethod<void>('focus', true);
      }
      startExample();
    });
  }

  void keepAwake(bool value) {
    if (_awake == value) return;
    _awake = value;
    _media.invokeMethod<void>('screen', value);
  }

  void _handleAudioRoute(dynamic event) {
    if (!active) return;
    final oldHeadphones = headphones;
    final wasActive = foreground;
    headphones = event['headphones'] == true;
    solidPanel = event['solid'] == true;
    _interrupted = event['interrupted'] == true;
    final removed = event['removed'] == true || oldHeadphones && !headphones;
    if (removed || oldHeadphones != headphones || wasActive != foreground) {
      updateRoomAvailability(removed: removed);
    }
    if (wasActive && !foreground) suspendExample();
    if (!wasActive && foreground) resumeExample();
    redraw();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!active) return;
    if (state == AppLifecycleState.detached) {
      closeMedia();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      final wasBackground = _background;
      _background = false;
      if (wasBackground && usesAudioFocus) {
        _media.invokeMethod<void>('focus', true);
      }
      if (wasBackground && foreground) {
        updateRoomAvailability();
        resumeExample();
      }
      if (foreground) onActive();
    } else if (!_background &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden)) {
      final wasActive = foreground;
      _background = true;
      if (wasActive) {
        updateRoomAvailability();
        suspendExample();
      }
      if (usesAudioFocus) _media.invokeMethod<void>('focus', false);
    }
    // Permission prompts can transiently make the app inactive.
    redraw();
  }

  void redraw() {
    if (active && mounted) setState(() {});
  }

  void startExample() {}
  void onActive() {}
  void updateRoomAvailability({bool removed = false}) {}
  void suspendExample() {}
  void resumeExample() {}
  void disposeExample();

  void closeMedia() {
    if (!active) return;
    active = false;

    account.session.removeListener(closeMedia);
    WidgetsBinding.instance.removeObserver(this);
    if (usesAudioFocus) _media.invokeMethod<void>('focus', false);
    keepAwake(false);
    _platform?.cancel();
    disposeExample();
  }

  void closeSheets() {
    if (active && route?.isActive == true && route?.isCurrent == false) {
      Navigator.of(context).popUntil((entry) => entry == route);
    }
  }

  void leave() {
    if (!active) return;
    closeSheets();
    closeMedia();
    if (route?.isCurrent == true) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    closeMedia();
    super.dispose();
  }
}
