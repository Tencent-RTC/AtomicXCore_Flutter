import 'package:atomic_x_core/atomicxcore.dart';

enum Capture { camera, microphone }

/// A permission prompt or an uncancellable open may outlive its page.
/// Defer recovery until the current owner's opens have actually settled.
class ExampleDeviceOwnership {
  ExampleDeviceOwnership(this._restore, {DeviceStore? devices})
    : devices = devices ?? DeviceStore.shared {
    _current = this;
  }
  static ExampleDeviceOwnership? _current;
  final DeviceStore devices;
  void Function(Capture)? _restore;
  final _openings = <Capture, int>{};
  final _deferred = <Capture>{};
  bool get ownsDevices => _current == this;

  void begin(Capture device) =>
      _openings[device] = (_openings[device] ?? 0) + 1;
  void finish(Capture device, {required bool lateSuccess}) {
    _openings[device] = _openings[device]! - 1;
    if (lateSuccess) {
      final owner = _current;
      if (owner == null) {
        if (device == Capture.camera) {
          devices.closeLocalCamera();
        } else {
          devices.closeLocalMicrophone();
        }
      } else {
        owner._deferred.add(device);
        owner._reconcile(device);
      }
    }
    _reconcile(device);
  }

  void _reconcile(Capture device) {
    if (ownsDevices &&
        (_openings[device] ?? 0) == 0 &&
        _deferred.remove(device)) {
      _restore?.call(device);
    }
  }

  void release() {
    if (ownsDevices) _current = null;
    _restore = null;
  }
}
