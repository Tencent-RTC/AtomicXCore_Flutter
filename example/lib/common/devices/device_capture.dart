import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../media_page.dart';
import '../ui/device_switch.dart';
import '../ui/notice.dart';
import 'example_device_ownership.dart';
import 'media_permission.dart';

export 'example_device_ownership.dart' show Capture;

/// Shared permission / request lifetime for hosts and camera-only previews.
/// The example decides which SDK operation to issue and how to handle failure.
mixin DeviceCapture<T extends StatefulWidget> on MediaPageState<T> {
  DeviceStore get devices => DeviceStore.shared;
  ExampleDeviceOwnership? _owner;
  int _captureCycle = 0;
  final _requests = <Capture, Object>{};
  final _timers = <Capture, Timer>{};
  final captureErrors = <Capture, String>{};
  final _denied = <Capture>{};
  final wanted = <Capture>{};
  final ready = <Capture>{};
  // Retry and “start again” reuse this State with the same shared DeviceStore.
  late final Listenable _changes = Listenable.merge([
    devices.state.cameraStatus,
    if (!cameraOnly) devices.state.microphoneStatus,
  ]);
  bool get hasDevices => _owner?.ownsDevices == true;
  bool get canCapture => hasDevices && foreground;
  bool pending(Capture kind) => _requests.containsKey(kind);
  bool get cameraOnly => false;
  void closeDevice(Capture kind) {
    if (kind == Capture.camera) {
      devices.closeLocalCamera();
    } else {
      devices.closeLocalMicrophone();
    }
  }

  bool allowed(Capture kind) => kind == Capture.camera || !cameraOnly;
  Future<CompletionHandler> openLocalCamera();
  Future<CompletionHandler> openLocalMicrophone();

  void clearCaptureErrors() {
    captureErrors.clear();
    _denied.clear();
  }

  void captureFailed(Capture kind, String message, {bool permission = false}) {
    captureErrors[kind] = message;
    if (permission) {
      _denied.add(kind);
    } else {
      _denied.remove(kind);
    }
    captureChanged();
  }

  void captureChanged() {
    captureErrors.removeWhere((kind, _) => ready.contains(kind));
    _denied.removeAll(ready);
    redraw();
  }

  bool isOn(Capture kind) =>
      (kind == Capture.camera
              ? devices.state.cameraStatus
              : devices.state.microphoneStatus)
          .value ==
      DeviceStatus.on;

  Widget captureSwitch(Capture kind) => DeviceSwitch(
    kind == Capture.camera ? l.commonCamera : l.commonMicrophone,
    isOn(kind),
    canCapture && allowed(kind) && !pending(kind)
        ? (value) => setCapture(kind, value)
        : null,
  );

  List<Widget> captureFeedback() => [
    for (final issue in captureErrors.values) Notice(issue, error: true),
    if (_denied.isNotEmpty)
      TextButton(
        onPressed: openAppSettings,
        child: Text(l.startLiveOpenSettings),
      ),
  ];

  void claimDevices() {
    _owner = ExampleDeviceOwnership(_handleLateOpen, devices: devices);
    _changes.addListener(captureChanged);
    wanted
      ..clear()
      ..add(Capture.camera);
    if (!cameraOnly) wanted.add(Capture.microphone);
  }

  Future<void> prepareDevices() async {
    final cycle = _captureCycle;
    for (final kind in Capture.values) {
      if (!canCapture || cycle != _captureCycle) return;
      if (!wanted.contains(kind) || !allowed(kind) || ready.contains(kind)) {
        continue;
      }
      if (pending(kind)) return;
      await setCapture(kind, true);
    }
  }

  Future<void> setCapture(Capture kind, bool enabled) async {
    final owner = _owner;
    if (owner == null || !canCapture || pending(kind) || !allowed(kind)) return;
    if (!enabled) {
      wanted.remove(kind);
      stopCapture(kind);
      return;
    }
    wanted.add(kind);
    final operation = Object();
    _requests[kind] = operation;
    final name = kind == Capture.camera ? l.commonCamera : l.commonMicrophone;
    bool valid() =>
        _requests[kind] == operation &&
        canCapture &&
        wanted.contains(kind) &&
        allowed(kind);
    void fail(String message, {bool permission = false}) {
      if (!valid()) return;
      wanted.remove(kind);
      _clearRequest(kind);
      captureFailed(kind, message, permission: permission);
    }

    redraw();
    try {
      final status = await mediaPermission(kind, valid);
      if (!valid()) return;
      if (!status.isGranted) {
        fail(
          status.isRestricted
              ? l.commonPermissionRestricted(name)
              : l.startLivePermissionMessage(name),
          permission: !status.isRestricted,
        );
        return;
      }
      owner.begin(kind);
      _timers[kind] = Timer(const Duration(seconds: 15), () {
        if (!valid()) return;
        fail(l.deviceControlOpenTimedOut(name));
        if (hasDevices && !pending(kind)) {
          closeDevice(kind);
          // Let the next device proceed even if this SDK Future never ends.
          prepareDevices();
        }
      });
      bool lateSuccess = false;
      try {
        final result = kind == Capture.camera
            ? await openLocalCamera()
            : await openLocalMicrophone();
        if (!valid()) {
          lateSuccess = result.isSuccess;
          return;
        }
        if (!result.isSuccess) {
          fail(
            l.startLiveCaptureStartFailed(
              name,
              result.errorCode,
              result.errorMessage ?? '',
            ),
          );
          return;
        }
        _clearRequest(kind);
        ready.add(kind);
        captureChanged();
      } finally {
        owner.finish(kind, lateSuccess: lateSuccess);
      }
    } catch (_) {
      fail(l.commonError);
    } finally {
      if (_requests[kind] == operation) _clearRequest(kind);
      redraw();
    }
  }

  void _clearRequest(Capture kind) {
    _requests.remove(kind);
    _timers.remove(kind)?.cancel();
    ready.remove(kind);
  }

  void stopCapture(Capture kind) {
    final started = ready.contains(kind) || _timers.containsKey(kind);
    _clearRequest(kind);
    if (!hasDevices) return;
    if (started || isOn(kind)) closeDevice(kind);
    redraw();
  }

  void _handleLateOpen(Capture kind) {
    if (ready.contains(kind) && allowed(kind)) return;
    // A new owner may still be waiting for permission. Keep its request alive.
    closeDevice(kind);
  }

  void suspendDevices() {
    // A late camera callback from before suspension must not open the mic.
    _captureCycle++;
    stopCapture(Capture.camera);
    if (!cameraOnly) stopCapture(Capture.microphone);
  }

  void releaseDevices() {
    if (_owner == null) return;
    _changes.removeListener(captureChanged);
    suspendDevices();
    _owner!.release();
    _owner = null;
  }
}
