import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/media_page.dart';
import '../../common/ui/example_page.dart';
import '../../common/ui/form_body.dart';
import '../../common/ui/notice.dart';
import '../../common/ui/room_entry.dart';
import '../../common/ui/video_screen.dart';

class WatchLivePage extends StatefulWidget {
  const WatchLivePage({super.key, this.playerFactory});
  final AtomicPlayer Function()? playerFactory;
  @override
  State<WatchLivePage> createState() => _WatchLivePageState();
}

class _WatchLivePageState extends MediaPageState<WatchLivePage> {
  final input = TextEditingController();
  AtomicPlayer? player;
  AtomicLiveWidget? video;
  PlayerListener? listener;
  Timer? timeout;
  String? error;

  void _showPlayback(String liveId) {
    if (!foreground || video != null) return;

    final view = video = createLiveView(AtomicLiveViewType.playView);
    error = null;
    redraw();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (active && video == view) startPlay(liveId, view);
    });
  }

  void startPlay(String liveId, AtomicLiveWidget view) {
    final attempt = player = widget.playerFactory?.call() ?? AtomicPlayer();
    void fail(String message) {
      if (player == attempt) stopPlay(message);
    }

    listener = PlayerListener(
      playerError: (code, detail) =>
          fail(l.watchLivePlaybackFailed(code.value, detail)),
      liveEnded: (reason) => fail(
        reason == EndedReason.endedByHost
            ? l.watchLiveEndedByHost
            : l.watchLiveEndedByServer,
      ),
      kickedOut: (_, message) =>
          fail(message.isEmpty ? l.watchLiveLeftRoom : message),
    );
    attempt.addListener(listener);
    attempt.state.playbackStatus.addListener(_handlePlaybackStatus);
    attempt.setView(view);
    timeout = Timer(
      const Duration(seconds: 25),
      () => fail(l.watchLivePlaybackTimedOut),
    );
    attempt.startPlay('livekit://liveid=$liveId');
    if (player == attempt && !foreground) attempt.setVolume(0);
  }

  bool get playing =>
      player?.state.playbackStatus.value == PlayerPlaybackStatus.playing;

  void _handlePlaybackStatus() {
    if (playing) timeout?.cancel();
    keepAwake(playing && foreground);
    redraw();
  }

  void stopPlay([String? reason]) {
    final current = player;
    if (video == null) return;
    player = null;
    timeout?.cancel();
    if (current != null && listener != null) {
      current.removeListener(listener);
      current.state.playbackStatus.removeListener(_handlePlaybackStatus);
      current.stopPlay();
      listener = null;
    }
    video = null;
    error = reason;
    if (active) keepAwake(false);
    redraw();
  }

  @override
  void suspendExample() {
    if (listener != null) player?.setVolume(0);
    keepAwake(false);
  }

  @override
  void resumeExample() {
    if (listener != null) player?.setVolume(100);
    keepAwake(playing);
  }

  @override
  void disposeExample() => stopPlay();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (video == null) {
      return ExamplePage(
        title: l.homeWatchLiveTitle,
        onBack: leave,
        body: FormBody(
          children: [
            RoomEntry(
              input: input,
              action: l.watchLivePlay,
              onSubmit: _showPlayback,
              error: error,
              onEdit: () => setState(() => error = null),
            ),
          ],
        ),
      );
    }
    return VideoScreen(
      title: l.homeWatchLiveTitle,
      onBack: leave,
      video: video,
      solid: solidPanel,
      panel: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (!playing) Notice(l.watchLiveConnecting, center: true),
          FilledButton(
            key: const Key('watchLive.stop'),
            onPressed: stopPlay,
            child: Text(l.watchLiveStop),
          ),
        ],
      ),
    );
  }
}
