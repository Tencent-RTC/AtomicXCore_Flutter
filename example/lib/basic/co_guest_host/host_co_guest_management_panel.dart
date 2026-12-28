import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/localization/app_localized.dart';
import '../../common/ui/application_row.dart';
import '../../common/ui/choice_menu.dart';
import '../../common/ui/confirm.dart';
import '../../common/ui/member_menu.dart';

enum SeatLayout {
  dynamicGrid(CoGuestLayoutTemplate.dynamicLayout, 8),
  dynamicFloat(CoGuestLayoutTemplate.floatLayout, 6),
  fixedFloat(CoGuestLayoutTemplate.columnLayout, 6),
  fixedGrid(CoGuestLayoutTemplate.gridLayout, 8);

  const SeatLayout(this.template, this.capacity);
  final CoGuestLayoutTemplate template;
  final int capacity;

  String nameFor(AppLocalizations l) => switch (this) {
    dynamicGrid => l.coGuestManagementDynamic,
    dynamicFloat => l.coGuestManagementFloat,
    fixedGrid => l.coGuestManagementGrid,
    fixedFloat => l.coGuestManagementColumn,
  };

  static SeatLayout? current(LiveInfo room, String liveId) {
    if (room.liveID != liveId) return null;
    final layout = switch (room.seatTemplate) {
      VideoDynamicGrid9Seats() => dynamicGrid,
      VideoDynamicFloat7Seats() => dynamicFloat,
      VideoFixedGrid9Seats() => fixedGrid,
      VideoFixedFloat7Seats() => fixedFloat,
      _ => null,
    };
    // 5.4.0+2 decodes unknown IDs as VideoDynamicGrid9Seats. Never
    // enforce a fictitious capacity when the original ID says otherwise.
    // ignore: deprecated_member_use
    return layout?.template.templateId == room.seatLayoutTemplateID
        ? layout
        : null;
  }
}

class HostCoGuestManagementPanel extends LiveFeaturePanel {
  const HostCoGuestManagementPanel(
    super.room, {
    super.key,
    this.guests,
    this.seats,
    this.rooms,
  });
  final CoGuestStore? guests;
  final LiveSeatStore? seats;
  final LiveListStore? rooms;
  @override
  State<HostCoGuestManagementPanel> createState() =>
      _HostCoGuestManagementPanelState();
}

class _HostCoGuestManagementPanelState
    extends PanelState<HostCoGuestManagementPanel> {
  late final guests = widget.guests ?? CoGuestStore.create(room.liveId);
  late final seats = widget.seats ?? LiveSeatStore.create(room.liveId);
  late final live =
      (widget.rooms ?? LiveListStore.shared).liveState.currentLive;
  SeatLayout? get layout => SeatLayout.current(live.value, room.liveId);
  bool configured = false;
  final resolved = <String>{};
  String? replying;

  @override
  void startPanel() {
    _configureSeats();
  }

  @override
  void availabilityChanged() {
    if (!configured && error == null) _configureSeats();
  }

  Future<void> _configureSeats() async {
    if (!enabled || configured) return;
    if (seats.liveSeatState.seatMode.value != SeatMode.apply &&
        !await runRoomRequest(() => seats.setSeatMode(SeatMode.apply))) {
      return;
    }
    if (!await runRoomRequest(
      () => guests.setLayoutTemplate(
        template: CoGuestLayoutTemplate.dynamicLayout,
      ),
    )) {
      return;
    }
    if (!valid) return;
    configured = true;
    watch(guests.coGuestState.connected);
    watch(live);
    guests.coGuestState.applicants.addListener(_handleApplicants);
    guests.addHostListener(listener);
    redraw();
  }

  // Cancellation and a second host's reply can precede the new SDK list.
  late final listener = HostListener(
    onGuestApplicationReceived: (user) {
      if (!valid) return;
      if (replying == user.userID) replying = null;
      resolved.remove(user.userID);
      redraw();
    },
    onGuestApplicationCancelled: _markResolved,
    onGuestApplicationProcessedByOtherHost: (user, _) => _markResolved(user),
  );

  void _markResolved(LiveUserInfo user) {
    if (!valid) return;
    resolved.add(user.userID);
    redraw();
  }

  void _handleApplicants() {
    final ids = guests.coGuestState.applicants.value
        .map((u) => u.userID)
        .toSet();
    resolved.retainAll(ids);
    if (!ids.contains(replying)) replying = null;
    redraw();
  }

  List<SeatUserInfo> get members {
    final seen = {room.userId};
    return guests.coGuestState.connected.value
        .where(
          (user) =>
              (user.liveID.isEmpty || user.liveID == room.liveId) &&
              user.role != Role.owner &&
              user.userID.trim().isNotEmpty &&
              seen.add(user.userID),
        )
        .toList();
  }

  List<LiveUserInfo> get applicants {
    final seen = {
      room.userId,
      ...resolved,
      ...members.map((user) => user.userID),
    };
    return guests.coGuestState.applicants.value
        .where((user) => user.userID.trim().isNotEmpty && seen.add(user.userID))
        .toList();
  }

  bool get full => layout != null && members.length >= layout!.capacity;

  Future<void> _replyToApplication(String id, bool accept) async {
    if (!enabled || !applicants.any((user) => user.userID == id)) return;
    if (accept && full) return;
    replying = id;
    final success = await runRoomRequest(
      () =>
          accept ? guests.acceptApplication(id) : guests.rejectApplication(id),
    );
    if (valid && success && replying == id) resolved.add(id);
    replying = null;
    redraw();
  }

  @override
  void stopPanel() {
    if (!configured) return;
    guests.coGuestState.applicants.removeListener(_handleApplicants);
    guests.removeHostListener(listener);
  }

  SeatUserInfo? _member(String id) =>
      members.where((u) => u.userID == id).firstOrNull;

  void _changeLayout(SeatLayout next) {
    if (!enabled || layout == next) return;
    if (members.length > next.capacity) {
      error = l.coGuestHostLayoutCapacity(next.capacity);
      redraw();
      return;
    }
    // Do not advance the checkmark until this room's currentLive changes.
    runRoomRequest(() => guests.setLayoutTemplate(template: next.template));
  }

  void _toggleGuestMicrophone(SeatUserInfo user) {
    if (!enabled ||
        _member(user.userID)?.allowOpenMicrophone != user.allowOpenMicrophone) {
      return;
    }
    runRoomRequest(
      () => user.allowOpenMicrophone
          ? seats.closeRemoteMicrophone(user.userID)
          : seats.openRemoteMicrophone(
              userID: user.userID,
              policy: DeviceControlPolicy.unlockOnly,
            ),
    );
  }

  Future<void> _disconnectAll() async {
    final ids = members.map((u) => u.userID).toList();
    if (!enabled || ids.isEmpty) return;
    final label = l.coGuestManagementDisconnectAll;
    if (!await confirmAction(
      context,
      label,
      l.coGuestManagementCount(ids.length),
      label,
    )) {
      return;
    }
    // There is no bulk removal API. Never remove someone who joined after the prompt.
    for (final id in ids) {
      if (!enabled) return;
      if (_member(id) == null) continue;
      if (!await runRoomRequest(() => seats.kickUserOutOfSeat(id))) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    if (!configured) {
      return buildControls([
        if (!busy)
          FilledButton(
            onPressed: enabled ? _configureSeats : null,
            child: Text(l.coGuestHostRetryConfiguration),
          ),
      ]);
    }
    final list = members;
    final requests = applicants;
    return buildControls(
      [
        ChoiceMenu(
          key: const Key('coGuestManagement.layout'),
          label: l.coGuestManagementLayout,
          options: [for (final option in SeatLayout.values) option.nameFor(l)],
          selected: layout?.index ?? -1,
          onSelected: enabled
              ? (i) => _changeLayout(SeatLayout.values[i])
              : null,
        ),
        Text(l.coGuestHostRequestCount(requests.length)),
        if (full) Text(l.coGuestHostFull),
        if (requests.isNotEmpty)
          SizedBox(
            height: 150,
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: requests.length,
              itemBuilder: (_, index) {
                final user = requests[index], id = user.userID;
                return ApplicationRow(
                  name: user.userName.isEmpty ? id : user.userName,
                  onAccept: enabled && !full
                      ? () => _replyToApplication(id, true)
                      : null,
                  onDecline: enabled
                      ? () => _replyToApplication(id, false)
                      : null,
                );
              },
            ),
          ),
        if (list.isNotEmpty)
          FilledButton.tonal(
            key: const Key('coGuestManagement.disconnectAll'),
            onPressed: enabled ? _disconnectAll : null,
            child: Text(
              l.coGuestManagementDisconnectAll,
              textAlign: TextAlign.center,
            ),
          ),
      ],
      detail: list.isEmpty
          ? l.coGuestManagementEmpty
          : l.coGuestManagementCount(list.length),
      table: list.isEmpty
          ? null
          : SizedBox(
              height: 170,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final user = list[i], id = user.userID;
                  return MemberMenu(
                    key: ValueKey(id),
                    enabled: enabled,
                    title: user.userName.isEmpty ? id : user.userName,
                    detail: user.allowOpenMicrophone
                        ? l.coGuestManagementMicAllowed(id)
                        : l.coGuestManagementMicLocked(id),
                    toggleLabel: user.allowOpenMicrophone
                        ? l.coGuestManagementMute
                        : l.coGuestManagementUnlock,
                    removeLabel: l.coGuestManagementRemove,
                    onToggle: () => _toggleGuestMicrophone(user),
                    onRemove: () {
                      if (enabled && _member(id) != null) {
                        runRoomRequest(() => seats.kickUserOutOfSeat(id));
                      }
                    },
                  );
                },
              ),
            ),
    );
  }
}
