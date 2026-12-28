import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/devices/camera_preview_state.dart';
import '../../common/ui/level_row.dart';

class BasicBeautyPage extends CameraPreviewPage {
  const BasicBeautyPage({super.key, super.pusher, super.devices, this.beauty});
  final BaseBeautyStore? beauty;
  @override
  State<BasicBeautyPage> createState() => _BasicBeautyPageState();
}

class _BasicBeautyPageState extends CameraPreviewState<BasicBeautyPage> {
  late final beauty = widget.beauty ?? BaseBeautyStore.shared;
  BaseBeautyState get state => beauty.baseBeautyState;
  double? originalSmooth, originalWhiteness, originalRuddy;
  late final Listenable changes;

  @override
  bool get cameraOnly => true;

  @override
  void didBindPreview() {
    changes = Listenable.merge([
      state.smoothLevel,
      state.whitenessLevel,
      state.ruddyLevel,
    ]);
    changes.addListener(redraw);
  }

  void _resetBeauty() {
    originalSmooth ??= state.smoothLevel.value;
    originalWhiteness ??= state.whitenessLevel.value;
    originalRuddy ??= state.ruddyLevel.value;
    beauty.reset();
  }

  @override
  void willReleasePreview() {
    changes.removeListener(redraw);
    if (!hasDevices) return;
    // Queue restores after the last edits even if their state is still pending.
    if (originalSmooth case final value?) beauty.setSmoothLevel(value);
    if (originalWhiteness case final value?) beauty.setWhitenessLevel(value);
    if (originalRuddy case final value?) beauty.setRuddyLevel(value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled =
        canCapture && devices.state.cameraStatus.value == DeviceStatus.on;
    Widget slider(String label, double value, ValueChanged<double> setLevel) =>
        LevelRow(
          label,
          value,
          enabled ? setLevel : null,
          max: 9,
          divisions: 90,
          indicator: value.toStringAsFixed(1),
        );
    return buildPreview(l.homeBasicBeautyTitle, [
      slider(l.basicBeautySmooth, state.smoothLevel.value, (level) {
        originalSmooth ??= state.smoothLevel.value;
        beauty.setSmoothLevel(level);
      }),
      slider(l.basicBeautyWhiteness, state.whitenessLevel.value, (level) {
        originalWhiteness ??= state.whitenessLevel.value;
        beauty.setWhitenessLevel(level);
      }),
      slider(l.basicBeautyRuddy, state.ruddyLevel.value, (level) {
        originalRuddy ??= state.ruddyLevel.value;
        beauty.setRuddyLevel(level);
      }),
      TextButton(
        key: const Key('basicBeauty.reset'),
        onPressed: enabled ? _resetBeauty : null,
        child: Text(l.basicBeautyReset),
      ),
      if (captureErrors.isNotEmpty)
        FilledButton.tonal(
          onPressed: canCapture && !pending(Capture.camera)
              ? () => setCapture(Capture.camera, true)
              : null,
          child: Text(l.commonRetry),
        ),
    ]);
  }
}
