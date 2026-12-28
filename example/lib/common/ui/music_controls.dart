import 'package:flutter/material.dart';

import '../localization/app_localized.dart';
import 'choice_menu.dart';
import 'level_row.dart';
import 'option_row.dart';

class MusicControls extends StatefulWidget {
  const MusicControls({
    super.key,
    required this.track,
    required this.onSelect,
    required this.status,
    required this.action,
    required this.onToggle,
    required this.onStop,
    required this.progress,
    required this.duration,
    required this.onSeek,
    required this.volume,
    required this.onVolume,
  });
  final int track, progress, duration, volume;
  final String status, action;
  final ValueChanged<int>? onSelect, onSeek, onVolume;
  final VoidCallback? onToggle, onStop;

  @override
  State<MusicControls> createState() => _MusicControlsState();
}

class _MusicControlsState extends State<MusicControls> {
  double? drag;
  String _formatTime(int ms) {
    final seconds = ms ~/ 1000;
    return "${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}";
  }

  @override
  void didUpdateWidget(MusicControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.track != oldWidget.track || widget.onSeek == null) drag = null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final canSeek = widget.duration > 0 && widget.onSeek != null;
    final progress = drag?.round() ?? widget.progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ChoiceMenu(
          label: l.backgroundMusicTrack,
          options: [
            l.backgroundMusicBright,
            l.backgroundMusicAfternoon,
            l.backgroundMusicQuiet,
          ],
          selected: widget.track,
          onSelected: widget.onSelect,
        ),
        Text(widget.status),
        LevelRow(
          l.backgroundMusicProgress,
          progress,
          canSeek ? (v) => setState(() => drag = v) : null,
          max: widget.duration > 0 ? widget.duration.toDouble() : 1,
          divisions: null,
          indicator: l.backgroundMusicProgressValue(
            _formatTime(progress),
            _formatTime(widget.duration),
          ),
          onChangeEnd: (v) {
            setState(() => drag = null);
            widget.onSeek?.call(v.round().clamp(0, widget.duration));
          },
        ),
        OptionRow(
          children: [
            FilledButton(
              key: const Key('backgroundMusic.play'),
              onPressed: widget.onToggle,
              child: Text(widget.action),
            ),
            FilledButton.tonal(
              key: const Key('backgroundMusic.stop'),
              onPressed: widget.onStop,
              child: Text(l.backgroundMusicStop),
            ),
          ],
        ),
        LevelRow(
          l.backgroundMusicVolume,
          widget.volume,
          widget.onVolume == null ? null : (v) => widget.onVolume!(v.round()),
        ),
      ],
    );
  }
}
