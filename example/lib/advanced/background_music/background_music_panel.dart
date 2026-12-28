import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/music_file.dart';
import '../../common/ui/music_controls.dart';

class BackgroundMusicPanel extends LiveFeaturePanel {
  const BackgroundMusicPanel(
    super.room, {
    super.key,
    this.store,
    this.load = MusicFile.fromAsset,
  });
  static const tracks = ['demo_bright', 'demo_afternoon', 'demo_quiet'];
  final MusicStore? store;
  final Future<MusicFile> Function(String name, int id) load;
  @override
  State<BackgroundMusicPanel> createState() => _BackgroundMusicPanelState();
}

class _BackgroundMusicPanelState extends PanelState<BackgroundMusicPanel>
    implements MusicListener {
  late final store = widget.store ?? MusicStore.create(liveID: room.liveId);
  MusicState get state => store.musicState;
  static int nextId = 0;
  int track = 0;
  Completer<CompletionHandler?>? stopped;
  MusicFile? file;
  Timer? deadline;
  late int routeLosses;
  int? mutedVolume;
  bool manualPause = false;

  MusicPlayStatus get status {
    if (stopped == null) return MusicPlayStatus.idle;
    if (file == null ||
        state.playURL.value != file!.path ||
        state.playStatus.value == MusicPlayStatus.idle) {
      return MusicPlayStatus.loading;
    }
    return state.playStatus.value;
  }

  @override
  void startPanel() {
    routeLosses = room.routeLosses;
    store.addMusicListener(this);
    state.playStatus.addListener(_handlePlayback);
    state.playURL.addListener(_handlePlayback);
    watch(state.playProgress);
    watch(state.totalDuration);
    watch(state.musicVolume);
  }

  Future<void> startPlay() async {
    if (!enabled || stopped != null) return;
    final id = ++nextId;
    final stop = stopped = Completer<CompletionHandler?>();
    error = null;
    deadline = Timer(const Duration(seconds: 20), () {
      error ??= l.backgroundMusicStartTimedOut;
      stopPlay();
    });
    redraw();
    try {
      final asset = await widget.load(BackgroundMusicPanel.tracks[track], id);
      if (!valid || stopped != stop) {
        asset.release?.call();
        return;
      }
      file = asset;
      // stopPlay can discard the native start callback. Release the page's
      // pending await on cancellation without waiting for that callback.
      final result = await Future.any([
        store.startPlay(AudioMusicParam(id: id, path: asset.path)),
        stop.future,
      ]);
      if (!valid || stopped != stop || result == null) return;
      if (!result.isSuccess) {
        error = l.watchLivePlaybackFailed(
          result.errorCode,
          result.errorMessage ?? '',
        );
        stopPlay(ended: true);
      }
    } catch (_) {
      if (!valid || stopped != stop) return;
      error = file == null ? l.backgroundMusicMissingFile : l.commonError;
      stopPlay();
    }
  }

  void _handlePlayback() {
    if (!valid) return;
    if (status == MusicPlayStatus.playing || status == MusicPlayStatus.paused) {
      deadline?.cancel();
    }
    if (manualPause && status == MusicPlayStatus.playing) store.pausePlay();
    redraw();
  }

  void _togglePlayback() {
    if (!enabled) return;
    switch (status) {
      case MusicPlayStatus.idle:
        startPlay();
      case MusicPlayStatus.playing:
        manualPause = true;
        store.pausePlay();
      case MusicPlayStatus.paused:
        manualPause = false;
        if (mutedVolume != null) store.setMusicVolume(mutedVolume!);
        mutedVolume = null;
        store.resumePlay();
      case MusicPlayStatus.loading:
        return;
    }
  }

  @override
  void availabilityChanged() {
    final unplugged = routeLosses != room.routeLosses;
    routeLosses = room.routeLosses;
    if (stopped == null || room.available && !unplugged) return;
    if (file == null) return stopPlay();
    manualPause = true;
    if (status == MusicPlayStatus.loading) {
      mutedVolume ??= state.musicVolume.value;
      if (state.musicVolume.value != 0) store.setMusicVolume(0);
    } else if (status == MusicPlayStatus.playing) {
      store.pausePlay();
    }
  }

  @override
  void onPlayCompleted(String playURL) {
    if (valid && file?.path == playURL) stopPlay(ended: true);
  }

  @override
  void onPlayError(String playURL, int code) {
    if (!valid || file?.path != playURL) return;
    error = l.backgroundMusicPlaybackError(code);
    // Startup also returns a result with the SDK message, after this event.
    if (deadline?.isActive != true) stopPlay(ended: true);
  }

  void stopPlay({bool ended = false}) {
    deadline?.cancel();
    stopped?.complete();
    stopped = null;
    manualPause = false;
    final asset = file;
    file = null;
    if (asset != null && !ended) store.stopPlay();
    if (valid && mutedVolume != null) store.setMusicVolume(mutedVolume!);
    mutedVolume = null;
    asset?.release?.call();
    redraw();
  }

  @override
  void stopPanel() {
    store.removeMusicListener(this);
    state.playStatus.removeListener(_handlePlayback);
    state.playURL.removeListener(_handlePlayback);
    stopPlay();
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    final current = status;
    final seekable =
        current == MusicPlayStatus.playing || current == MusicPlayStatus.paused;
    return buildControls([
      MusicControls(
        track: track,
        onSelect: enabled
            ? (index) {
                if (!enabled || index == track) return;
                stopPlay();
                track = index;
                error = null;
              }
            : null,
        status: switch (current) {
          MusicPlayStatus.playing => l.backgroundMusicPlaying,
          MusicPlayStatus.paused => l.backgroundMusicPaused,
          MusicPlayStatus.idle => l.backgroundMusicIdle,
          MusicPlayStatus.loading => l.backgroundMusicLoading,
        },
        action: current == MusicPlayStatus.playing
            ? l.backgroundMusicPause
            : current == MusicPlayStatus.paused
            ? l.backgroundMusicResume
            : l.backgroundMusicPlay,
        onToggle: enabled && current != MusicPlayStatus.loading
            ? _togglePlayback
            : null,
        onStop: stopped == null ? null : stopPlay,
        progress: seekable ? state.playProgress.value : 0,
        duration: seekable ? state.totalDuration.value : 0,
        onSeek: enabled && seekable ? store.seek : null,
        volume: mutedVolume ?? state.musicVolume.value,
        onVolume: enabled
            ? (v) {
                if (mutedVolume == null) {
                  store.setMusicVolume(v);
                } else {
                  setState(() => mutedVolume = v);
                }
              }
            : null,
      ),
    ]);
  }
}
