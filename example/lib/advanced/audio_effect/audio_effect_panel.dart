import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/ui/choice_menu.dart';
import '../../common/ui/device_switch.dart';
import '../../common/ui/level_row.dart';
import '../../common/ui/notice.dart';
import '../../common/ui/option_row.dart';

class AudioEffectPanel extends LiveFeaturePanel {
  const AudioEffectPanel(super.room, {super.key, this.store, this.microphone});
  final AudioEffectStore? store;
  final ValueListenable<DeviceStatus>? microphone;

  @override
  State<AudioEffectPanel> createState() => _AudioEffectPanelState();
}

class _AudioEffectPanelState extends PanelState<AudioEffectPanel> {
  late final store = widget.store ?? AudioEffectStore.shared;
  late final mic =
      widget.microphone ?? DeviceStore.shared.state.microphoneStatus;
  AudioEffectState get state => store.audioEffectState;
  late final AudioChangerType changer;
  late final AudioReverbType reverb;
  late final int volume;
  late final bool monitoring;
  late int routeLosses;
  bool requested = false;
  bool get headphonesReady =>
      room.headphones && mic.value == DeviceStatus.on && room.foreground;
  bool get canMonitor => enabled && headphonesReady;

  @override
  void startPanel() {
    changer = state.audioChangerType.value;
    reverb = state.audioReverbType.value;
    volume = state.earMonitorVolume.value;
    monitoring = state.isEarMonitorOpened.value;
    routeLosses = room.routeLosses;
    if (monitoring) store.setVoiceEarMonitorEnable(false);
    watch(state.audioChangerType);
    watch(state.audioReverbType);
    watch(state.earMonitorVolume);
    state.isEarMonitorOpened.addListener(_checkEarMonitor);
    mic.addListener(_checkEarMonitor);
  }

  @override
  void availabilityChanged() => _checkEarMonitor();

  void _checkEarMonitor() {
    if (!valid) return;
    if (!canMonitor || routeLosses != room.routeLosses) {
      if (requested && !state.isEarMonitorOpened.value) {
        store.setVoiceEarMonitorEnable(false);
      }
      requested = false;
    }
    routeLosses = room.routeLosses;
    // A delayed enable after the headset was unplugged must not reopen monitoring.
    if (!requested && state.isEarMonitorOpened.value) {
      store.setVoiceEarMonitorEnable(false);
    }
    redraw();
  }

  void _setEarMonitor(bool value) {
    if (!canMonitor) return;
    setState(() => requested = value);
    store.setVoiceEarMonitorEnable(value);
  }

  @override
  void stopPanel() {
    mic.removeListener(_checkEarMonitor);
    state.isEarMonitorOpened.removeListener(_checkEarMonitor);
    if (requested || state.isEarMonitorOpened.value) {
      store.setVoiceEarMonitorEnable(false);
    }
    // These setters are asynchronous. Restore after any pending edit.
    store.setAudioChangerType(changer);
    store.setAudioReverbType(reverb);
    store.setVoiceEarMonitorVolume(volume);
    if (monitoring && headphonesReady) store.setVoiceEarMonitorEnable(true);
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    final monitorOn = canMonitor && requested && state.isEarMonitorOpened.value;
    final voices = {
      AudioChangerType.none: l.audioEffectOriginal,
      AudioChangerType.child: l.audioEffectChild,
      AudioChangerType.littleGirl: l.audioEffectGirl,
      AudioChangerType.man: l.audioEffectMan,
      AudioChangerType.ethereal: l.audioEffectEthereal,
    };
    final reverbs = {
      AudioReverbType.none: l.audioEffectNoReverb,
      AudioReverbType.ktv: l.audioEffectKTV,
      AudioReverbType.metallic: l.audioEffectMetallic,
      AudioReverbType.deep: l.audioEffectDeep,
      AudioReverbType.loud: l.audioEffectLoud,
    };
    return buildControls([
      OptionRow(
        children: [
          ChoiceMenu(
            label: l.audioEffectChanger,
            options: voices.values.toList(),
            selected: voices.keys.toList().indexOf(
              state.audioChangerType.value,
            ),
            onSelected: enabled
                ? (i) {
                    if (enabled) {
                      store.setAudioChangerType(voices.keys.elementAt(i));
                    }
                  }
                : null,
          ),
          ChoiceMenu(
            label: l.audioEffectReverb,
            options: reverbs.values.toList(),
            selected: reverbs.keys.toList().indexOf(
              state.audioReverbType.value,
            ),
            onSelected: enabled
                ? (i) {
                    if (enabled) {
                      store.setAudioReverbType(reverbs.keys.elementAt(i));
                    }
                  }
                : null,
          ),
        ],
      ),
      DeviceSwitch(
        l.audioEffectEarMonitor,
        monitorOn,
        canMonitor ? _setEarMonitor : null,
      ),
      LevelRow(
        l.audioEffectEarVolume,
        state.earMonitorVolume.value,
        monitorOn ? (v) => store.setVoiceEarMonitorVolume(v.round()) : null,
      ),
      if (!headphonesReady) Notice(l.audioEffectHeadphoneHint),
    ]);
  }
}
