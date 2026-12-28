import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/ui/comment_history.dart';

class BarragePanel extends LiveFeaturePanel {
  const BarragePanel(super.room, {super.key, this.store, this.audience});
  final BarrageStore? store;
  final LiveAudienceStore? audience;
  @override
  State<BarragePanel> createState() => _BarragePanelState();
}

class _BarragePanelState extends PanelState<BarragePanel> {
  late final store = widget.store ?? BarrageStore.create(room.liveId);
  late final bans = (widget.audience ?? LiveAudienceStore.create(room.liveId))
      .liveAudienceState
      .messageBannedUserList;
  bool get muted =>
      store.barrageState.isMessageDisable.value ||
      bans.value.any((user) => user.userID == room.userId);
  final input = TextEditingController();

  @override
  void startPanel() {
    watch(bans);
    watch(store.barrageState.messageList);
    watch(store.barrageState.isMessageDisable);
  }

  Future<void> _sendTextMessage() async {
    if (!enabled || muted) return;
    final draft = input.text;
    final text = draft.trim();
    if (text.isEmpty || text.characters.length > 200) {
      error = l.barrageInvalidText;
      message = null;
      redraw();
      return;
    }
    final sent = await runRoomRequest(() => store.sendTextMessage(text: text));
    if (!valid || !sent) return;
    if (input.text == draft) input.clear();
    message = l.barrageSent;
    redraw();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    final comments = store.barrageState.messageList.value.reversed
        .where(
          (item) =>
              item.messageType == BarrageType.text &&
              (item.liveID.isEmpty || item.liveID == room.liveId),
        )
        .take(100);
    return buildControls([
      CommentHistory([
        for (final item in comments)
          (
            item.sender.userName.isEmpty
                ? item.sender.userID
                : item.sender.userName,
            item.textContent,
          ),
      ]),
      if (muted) Text(l.barrageDisabled),
      TextField(
        controller: input,
        enabled: room.available && !muted,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _sendTextMessage(),
        decoration: InputDecoration(labelText: l.barrageInput),
      ),
      FilledButton(
        key: const Key('barrage.send'),
        onPressed: enabled && !muted ? _sendTextMessage : null,
        child: Text(l.barrageSend),
      ),
    ]);
  }
}
