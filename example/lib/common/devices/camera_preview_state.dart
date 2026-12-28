import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../media_page.dart';
import '../ui/video_screen.dart';
import 'device_capture.dart';

export 'device_capture.dart' show Capture;

abstract class CameraPreviewPage extends StatefulWidget {
  const CameraPreviewPage({super.key, this.pusher, this.devices});
  final AtomicPusher? pusher;
  final DeviceStore? devices;
}

/// Owns the local canvas and permissions. Only the host example starts a push.
abstract class CameraPreviewState<T extends CameraPreviewPage>
    extends MediaPageState<T>
    with DeviceCapture {
  AtomicPusher get pusher => widget.pusher ?? AtomicPusher.shared;
  @override
  DeviceStore get devices => widget.devices ?? super.devices;
  AtomicLiveWidget? preview;
  DeviceInfo? _originalCamera;

  bool get prepared => canCapture && wanted.every(ready.contains);
  void didBindPreview() {}
  void willReleasePreview() {}

  @override
  void startExample() => startPreview();

  void startPreview() {
    if (!foreground || preview != null) return;
    clearCaptureErrors();
    final view = preview = createLiveView(AtomicLiveViewType.pushView);
    redraw();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!active || preview != view) return;
      _bindCameraPreview(view);
    });
  }

  void _bindCameraPreview(AtomicLiveWidget view) {
    _originalCamera = devices.state.currentCamera.value;
    claimDevices();
    pusher.setView(view);
    didBindPreview();
    prepareDevices();
  }

  @override
  Future<CompletionHandler> openLocalCamera() => devices.openLocalCamera(true);

  @override
  Future<CompletionHandler> openLocalMicrophone() =>
      devices.openLocalMicrophone();

  void restoreCameraSelection() {
    final camera = _originalCamera;
    if (camera != null &&
        camera.deviceId.isNotEmpty &&
        isOn(Capture.camera) &&
        camera.deviceId != devices.state.currentCamera.value.deviceId) {
      devices.setCurrentCamera(camera);
    }
  }

  @override
  void closeDevice(Capture kind) {
    if (kind == Capture.camera) restoreCameraSelection();
    super.closeDevice(kind);
  }

  @override
  void suspendExample() => suspendDevices();

  @override
  void resumeExample() {
    if (hasDevices) {
      prepareDevices();
    } else {
      startPreview();
    }
  }

  void stopPreview() {
    if (preview == null) return;
    preview = null;
    final owns = hasDevices;
    if (_originalCamera != null) willReleasePreview();
    releaseDevices();
    if (owns) pusher.release();
    _originalCamera = null;
  }

  @override
  void disposeExample() => stopPreview();

  Widget buildPreview(
    String title,
    List<Widget> controls, {
    VoidCallback? onBack,
    bool confirmBack = false,
    bool showLive = false,
  }) {
    final cameraOn =
        hasDevices && devices.state.cameraStatus.value == DeviceStatus.on;
    final children = [...captureFeedback(), ...controls];
    return VideoScreen(
      title: title,
      video: preview,
      onBack: onBack ?? leave,
      confirmBack: confirmBack,
      solid: solidPanel,
      placeholder: showLive || cameraOn
          ? null
          : pending(Capture.camera)
          ? l.startLiveOpeningCamera
          : l.startLiveCameraOff,
      panel: children.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: children,
            ),
    );
  }
}
