import 'dart:async';

import 'package:permission_handler/permission_handler.dart';

import 'example_device_ownership.dart';

/// Both mobile platforms allow only one permission prompt at a time.
Future<void>? _pending;
Future<PermissionStatus> mediaPermission(
  Capture device,
  bool Function() valid,
) async {
  final previous = _pending;
  final done = Completer<void>();
  _pending = done.future;
  try {
    if (previous != null) await previous;
    if (!valid()) return PermissionStatus.denied;
    final permission = device == Capture.camera
        ? Permission.camera
        : Permission.microphone;
    final status = await permission.status;
    if (!valid() ||
        status.isGranted ||
        status.isRestricted ||
        status.isPermanentlyDenied) {
      return status;
    }
    return await permission.request();
  } finally {
    if (_pending == done.future) _pending = null;
    done.complete();
  }
}
