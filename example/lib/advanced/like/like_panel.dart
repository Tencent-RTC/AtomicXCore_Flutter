import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/ui/notice.dart';

class LikePanel extends LiveFeaturePanel {
  const LikePanel(super.room, {super.key, this.store, this.elapsed});
  final LikeStore? store;
  final Duration Function()? elapsed;
  @override
  State<LikePanel> createState() => _LikePanelState();
}

class _LikePanelState extends PanelState<LikePanel> {
  late final store = widget.store ?? LikeStore.create(room.liveId);
  late final listener = LikeListener(
    onReceiveLikesMessage: (id, count, sender) {
      if (!valid || id != room.liveId) return;
      final name = sender.userName.isEmpty ? sender.userID : sender.userName;
      latest = l.likeLatest(name, count);
      redraw();
    },
  );
  String? latest;
  // Only the six-second limit follows the user between rooms.
  static final clock = Stopwatch()..start();
  Duration get now => widget.elapsed?.call() ?? clock.elapsed;
  static Duration? lastSent;
  Timer? scheduled;
  int pending = 0;

  @override
  void startPanel() {
    watch(store.likeState.totalLikeCount);
    store.addLikeListener(listener);
  }

  void _queueLike() {
    if (!valid || !room.available) return;
    pending++;
    redraw();
    _scheduleBatch();
  }

  @override
  void availabilityChanged() {
    if (!room.available) {
      scheduled?.cancel();
      scheduled = null;
    } else {
      _scheduleBatch();
    }
  }

  void _scheduleBatch() {
    if (!enabled || pending == 0 || scheduled != null) return;
    // Interval is measured between real calls, not between taps or callbacks.
    final delay = lastSent == null
        ? Duration.zero
        : lastSent! + const Duration(seconds: 6) - now;
    if (delay > Duration.zero) {
      scheduled = Timer(
        Duration(milliseconds: (delay.inMicroseconds / 1000).ceil()),
        () {
          scheduled = null;
          _scheduleBatch();
        },
      );
      return;
    }
    _sendLike();
  }

  Future<void> _sendLike() async {
    final count = pending;
    pending = 0;
    await runRoomRequest(() {
      lastSent = now;
      return store.sendLike(count);
    });
    if (!valid) return;
    // A failed batch is never requeued. New taps stay independent.
    _scheduleBatch();
  }

  @override
  void stopPanel() {
    scheduled?.cancel();
    pending = 0;
    store.removeLikeListener(listener);
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    return buildControls(
      [
        FilledButton.tonal(
          key: const Key('like.send'),
          onPressed: room.available ? _queueLike : null,
          child: Text(l.likeSend),
        ),
      ],
      detail: l.likeTotal(store.likeState.totalLikeCount.value),
      table: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (pending > 0) Notice(l.likePending(pending)),
          if (latest != null) Notice(latest!),
        ],
      ),
    );
  }
}
