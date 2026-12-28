import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/ui/confirm.dart';
import '../../common/ui/member_menu.dart';

class AudienceManagementPanel extends LiveFeaturePanel {
  const AudienceManagementPanel(super.room, {super.key, this.store});
  final LiveAudienceStore? store;
  @override
  State<AudienceManagementPanel> createState() =>
      _AudienceManagementPanelState();
}

class _AudienceManagementPanelState
    extends PanelState<AudienceManagementPanel> {
  late final store = widget.store ?? LiveAudienceStore.create(room.liveId);
  LiveAudienceState get state => store.liveAudienceState;

  String? latestEvent;
  bool _isAudience(String id) =>
      state.audienceList.value.any((user) => user.userID == id);

  bool _isBanned(String id) =>
      state.messageBannedUserList.value.any((u) => u.userID == id);
  String _displayName(LiveUserInfo user) =>
      user.userName.isEmpty ? user.userID : user.userName;
  late final listener = LiveAudienceListener(
    onAudienceJoined: (user) =>
        _showAudienceEvent(l.audienceJoined(_displayName(user))),
    onAudienceLeft: (user) =>
        _showAudienceEvent(l.audienceLeft(_displayName(user))),
  );

  void _showAudienceEvent(String value) {
    if (!valid) return;
    latestEvent = value;
    redraw();
  }

  @override
  void startPanel() {
    watch(state.audienceCount);
    watch(state.audienceList);
    watch(state.messageBannedUserList);
    store.addLiveAudienceListener(listener);
  }

  Future<void> _confirmKick(String id) async {
    if (!enabled || !_isAudience(id)) return;
    if (!await confirmAction(
      context,
      l.audienceKick,
      l.audienceKickPrompt(id),
      l.audienceKick,
    )) {
      return;
    }
    _kickUserOutOfRoom(id);
  }

  void _kickUserOutOfRoom(String id) {
    if (!enabled || !_isAudience(id)) return;
    runRoomRequest(() => store.kickUserOutOfRoom(id));
  }

  void _disableSendMessage(String id, {required bool isDisable}) {
    if (!enabled || !_isAudience(id) || _isBanned(id) == isDisable) return;
    runRoomRequest(
      () => store.disableSendMessage(userID: id, isDisable: isDisable),
    );
  }

  @override
  void stopPanel() => store.removeLiveAudienceListener(listener);

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    final count = state.audienceCount.value;
    final list = state.audienceList.value
        .where((u) => u.userID.trim().isNotEmpty && u.userID != room.userId)
        .toList();
    return buildControls(
      [
        if (latestEvent != null) Text(latestEvent!),
        FilledButton.tonal(
          key: const Key('audience.refresh'),
          onPressed: enabled
              ? () => runRoomRequest(store.fetchAudienceList)
              : null,
          child: Text(l.commonRefresh),
        ),
      ],
      detail: count == 0 && list.isEmpty
          ? l.audienceEmpty
          : l.audienceCount(count),
      table: list.isEmpty
          ? null
          : SizedBox(
              height: 170,
              child: ListView.builder(
                primary: false,
                padding: EdgeInsets.zero,
                itemCount: list.length,
                itemBuilder: (_, index) {
                  final user = list[index], id = user.userID;
                  final banned = _isBanned(id);
                  return MemberMenu(
                    key: ValueKey(id),
                    enabled: enabled,
                    title: _displayName(user),
                    detail: banned
                        ? l.audienceMutedUser(id)
                        : l.audienceActiveUser(id),
                    toggleLabel: banned ? l.audienceUnmute : l.audienceMute,
                    removeLabel: l.audienceKick,
                    onToggle: () => _disableSendMessage(id, isDisable: !banned),
                    onRemove: () => _confirmKick(id),
                  );
                },
              ),
            ),
    );
  }
}
