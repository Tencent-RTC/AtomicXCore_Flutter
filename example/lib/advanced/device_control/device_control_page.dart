import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/devices/camera_preview_state.dart';
import '../../common/ui/device_switch.dart';
import '../../common/ui/level_row.dart';

class DeviceControlPage extends CameraPreviewPage {
  const DeviceControlPage({super.key, super.pusher, super.devices});
  @override
  State<DeviceControlPage> createState() => _DeviceControlPageState();
}

class _DeviceControlPageState extends CameraPreviewState<DeviceControlPage> {
  DeviceState get state => devices.state;
  // Snapshot on first edit. A setter can still be in flight on exit.
  MirrorType? originalMirror;
  int? originalMicVolume, originalSpeakerVolume;
  late final Listenable settings;
  bool? frontOnReopen;

  @override
  void didBindPreview() {
    settings = Listenable.merge([
      state.localMirrorType,
      state.isFrontCamera,
      state.currentCamera,
      state.cameraList,
      state.microphoneVolume,
      state.speakerVolume,
    ]);
    settings.addListener(redraw);
  }

  @override
  Future<CompletionHandler> openLocalCamera() =>
      devices.openLocalCamera(frontOnReopen ?? state.isFrontCamera.value);

  @override
  Future<CompletionHandler> openLocalMicrophone() =>
      devices.openLocalMicrophone();

  @override
  void closeDevice(Capture kind) {
    if (kind == Capture.camera) {
      if (state.cameraStatus.value == DeviceStatus.on) {
        frontOnReopen = state.isFrontCamera.value;
        restoreCameraSelection();
      }
      devices.closeLocalCamera();
    } else {
      devices.closeLocalMicrophone();
    }
  }

  void _switchMirror(bool enabled) {
    originalMirror ??= state.localMirrorType.value;
    devices.switchMirror(enabled ? MirrorType.enable : MirrorType.disable);
  }

  void _setMicrophoneVolume(double volume) {
    originalMicVolume ??= state.microphoneVolume.value;
    devices.setMicrophoneVolume(volume.round());
  }

  void _setSpeakerVolume(double volume) {
    originalSpeakerVolume ??= state.speakerVolume.value;
    devices.setSpeakerVolume(volume.round());
  }

  @override
  void willReleasePreview() {
    settings.removeListener(redraw);
    if (!hasDevices) return;
    if (originalMirror case final mirror?) devices.switchMirror(mirror);
    if (originalMicVolume case final volume?) {
      devices.setMicrophoneVolume(volume);
    }
    if (originalSpeakerVolume case final volume?) {
      devices.setSpeakerVolume(volume);
    }
  }

  @override
  Widget build(BuildContext context) {
    final camera = state.cameraStatus.value == DeviceStatus.on;
    final mic = state.microphoneStatus.value == DeviceStatus.on;
    final mirrored =
        state.localMirrorType.value == MirrorType.enable ||
        state.localMirrorType.value == MirrorType.auto &&
            state.isFrontCamera.value;
    final other = state.cameraList.value
        .where((item) => item.deviceId != state.currentCamera.value.deviceId)
        .firstOrNull;
    final canSwitch = canCapture && camera && !pending(Capture.camera);
    return buildPreview(l.homeDeviceControlTitle, [
      captureSwitch(Capture.camera),
      captureSwitch(Capture.microphone),
      DeviceSwitch(
        l.startLiveLocalMirror,
        mirrored,
        canSwitch ? _switchMirror : null,
      ),
      OutlinedButton.icon(
        key: const Key('device.flipCamera'),
        icon: const Icon(Icons.flip_camera_ios_outlined),
        onPressed: canSwitch && other != null
            ? () => devices.setCurrentCamera(other)
            : null,
        label: Text(
          state.isFrontCamera.value ? l.deviceSwitchBack : l.deviceSwitchFront,
          textAlign: TextAlign.center,
        ),
      ),
      LevelRow(
        l.deviceControlMicrophoneVolume,
        state.microphoneVolume.value,
        canCapture && mic ? _setMicrophoneVolume : null,
      ),
      LevelRow(
        l.deviceControlSpeakerVolume,
        state.speakerVolume.value,
        canCapture ? _setSpeakerVolume : null,
      ),
    ]);
  }
}
