import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../app/example_list/example_catalog.dart';
import 'live_channel_state.dart';
import 'live_feature_panel.dart';
import 'ui/example_page.dart';
import 'ui/form_body.dart';

class LiveChannelPage extends StatefulWidget {
  const LiveChannelPage(
    this.example,
    this.panel, {
    super.key,
    this.onHost,
    this.playerFactory,
  });
  final ExampleId example;
  final PanelBuilder panel;
  final VoidCallback? onHost;
  final AtomicPlayer Function()? playerFactory;

  @override
  State<LiveChannelPage> createState() => _LiveChannelPageState();
}

class _LiveChannelPageState extends LiveChannelState<LiveChannelPage> {
  LiveRoom? room;

  @override
  AtomicPlayer createPlayer() =>
      widget.playerFactory?.call() ?? super.createPlayer();

  @override
  void didJoinChannel(String liveId) {
    room = LiveRoom(
      liveId: liveId,
      userId: account.userId,
      retryStream: leaveChannel,
    );
    updateRoomAvailability();
  }

  @override
  void updateRoomAvailability({bool removed = false}) =>
      room?.updateAvailability(connected: true, foreground: foreground);

  @override
  void willLeaveChannel() {
    room?.close();
    room = null;
  }

  void _startHosting() {
    if (!foreground || player != null) return;
    FocusScope.of(context).unfocus();
    closeMedia();
    widget.onHost!();
  }

  @override
  Widget build(BuildContext context) => ExamplePage(
    title: widget.example.labels(l).$1,
    onBack: leave,
    body: room == null
        ? buildChannelEntry(
            action: widget.onHost == null ? null : l.giftJoin,
            hostButton: widget.onHost == null
                ? null
                : FilledButton.tonal(
                    key: const Key('gift.host'),
                    onPressed: player == null ? _startHosting : null,
                    child: Text(l.giftHost, textAlign: TextAlign.center),
                  ),
          )
        : FormBody(
            children: [
              KeyedSubtree(key: ObjectKey(room), child: widget.panel(room!)),
            ],
          ),
  );
}
