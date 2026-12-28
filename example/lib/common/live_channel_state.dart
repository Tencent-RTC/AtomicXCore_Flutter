import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'media_page.dart';
import 'ui/form_body.dart';
import 'ui/room_entry.dart';

/// Channel membership comes only from joinChannel, independently of playback.
abstract class LiveChannelState<T extends StatefulWidget>
    extends MediaPageState<T> {
  final input = TextEditingController();
  AtomicPlayer? player;
  PlayerListener? _events;
  Timer? _timeout;
  String? liveId, error;

  AtomicPlayer createPlayer() => AtomicPlayer();
  void didJoinChannel(String liveId);
  void willLeaveChannel();

  Future<void> joinChannel(String id) async {
    if (!foreground || player != null) return;
    final attempt = player = createPlayer();
    void fail(String reason) {
      if (player == attempt) leaveChannel(reason);
    }

    error = null;
    _events = PlayerListener(
      playerError: (code, detail) => fail(l.channelError(code.value, detail)),
      liveEnded: (reason) => fail(
        reason == EndedReason.endedByHost
            ? l.watchLiveEndedByHost
            : l.watchLiveEndedByServer,
      ),
      kickedOut: (_, detail) =>
          fail(detail.isEmpty ? l.watchLiveLeftRoom : detail),
    );
    attempt.addListener(_events);
    _timeout = Timer(
      const Duration(seconds: 20),
      () => fail(l.watchLiveJoinTimedOut),
    );
    redraw();
    try {
      final result = await attempt.joinChannel(id);
      if (player != attempt) return;
      _timeout?.cancel();
      if (!result.isSuccess) {
        fail(
          l.watchLiveJoinFailed(result.errorCode, result.errorMessage ?? ''),
        );
        return;
      }
      liveId = id;
      didJoinChannel(id);
      redraw();
    } catch (_) {
      fail(l.commonError);
    }
  }

  void leaveChannel([String? reason]) {
    final current = player;
    if (current == null) return;
    _timeout?.cancel();
    current.removeListener(_events);
    _events = null;
    player = null;
    if (liveId != null) willLeaveChannel();
    current.leaveChannel();
    liveId = null;
    error = reason;
    closeSheets();
    redraw();
  }

  Widget buildChannelEntry({Widget? hostButton, String? action}) => FormBody(
    children: [
      RoomEntry(
        input: input,
        action: player == null
            ? action ?? l.watchLiveJoinRoom
            : l.coGuestEntering,
        joining: player != null,
        hostButton: hostButton,
        onSubmit: joinChannel,
        error: error,
        onEdit: () => setState(() => error = null),
      ),
    ],
  );

  @override
  void disposeExample() => leaveChannel();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }
}
