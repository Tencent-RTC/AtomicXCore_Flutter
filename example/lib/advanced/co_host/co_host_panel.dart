import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/ui/room_entry.dart';
import '../../common/ui/host_actions.dart';

class CoHostPanel extends LiveFeaturePanel {
  const CoHostPanel(super.room, {super.key, this.hosts});
  final CoHostStore? hosts;
  @override
  State<CoHostPanel> createState() => CoHostPanelState<CoHostPanel>();
}

enum _Phase { idle, inviting, incoming, joining, connected, leaving }

class CoHostPanelState<T extends CoHostPanel> extends PanelState<T> {
  late final hosts = widget.hosts ?? CoHostStore.create(room.liveId);
  late final state = hosts.coHostState;
  final input = TextEditingController();
  var _phase = _Phase.idle;
  String _target = '';

  SeatUserInfo? get remoteHost => state.connected.value
      .where(
        (seat) =>
            seat.liveID.isNotEmpty &&
            seat.liveID != room.liveId &&
            seat.userID.isNotEmpty &&
            (_target.isEmpty || seat.liveID == _target),
      )
      .firstOrNull;

  @override
  void startPanel() {
    hosts.addCoHostListener(_listener);
    state.connected.addListener(_syncConnection);
    state.applicant.addListener(_syncConnection);
    _syncConnection();
  }

  void _syncConnection() {
    if (!valid) return;
    final host = remoteHost;
    final applicant = state.applicant.value?.liveID ?? '';
    if (host != null &&
        _phase != _Phase.connected &&
        _phase != _Phase.leaving) {
      _target = host.liveID;
      _showConnection(_Phase.connected);
    } else if (host == null &&
        (_phase == _Phase.connected || _phase == _Phase.leaving)) {
      onHostDisconnected();
      _showConnection(_Phase.idle);
    } else if (_phase == _Phase.idle && applicant.isNotEmpty && !busy) {
      _target = applicant;
      _showConnection(_Phase.incoming);
    }
  }

  Future<void> requestHostConnection(String id) async {
    if (!enabled || _phase != _Phase.idle) return;
    if (state.applicant.value != null || remoteHost != null) return;
    if (id == room.liveId) return setState(() => error = l.coHostSelf);
    _target = id;
    _phase = _Phase.inviting;
    final ok = await runRoomRequest(
      () => hosts.requestHostConnection(
        targetHostLiveID: id,
        layoutTemplate: CoHostLayoutTemplate.hostVideoLandscapeFixed2Seats,
        timeout: 15,
      ),
    );
    if (valid && !ok && _phase == _Phase.inviting) _showConnection(_Phase.idle);
  }

  Future<void> _respondToHost(bool accept) async {
    if (!enabled || _phase != _Phase.incoming || remoteHost != null) return;
    if (state.applicant.value?.liveID != _target) return;
    final ok = await runRoomRequest(
      () => accept
          ? hosts.acceptHostConnection(_target)
          : hosts.rejectHostConnection(_target),
    );
    if (ok && valid && _phase == _Phase.incoming) {
      _showConnection(accept ? _Phase.joining : _Phase.idle);
    }
  }

  Future<void> cancelHostConnection() async {
    if (!enabled || _phase != _Phase.inviting || remoteHost != null) return;
    if (await runRoomRequest(() => hosts.cancelHostConnection(_target)) &&
        valid &&
        _phase == _Phase.inviting) {
      _showConnection(_Phase.idle);
    }
  }

  Future<void> exitHostConnection() async {
    if (!enabled || remoteHost == null) return;
    _phase = _Phase.leaving;
    final ok = await runRoomRequest(hosts.exitHostConnection);
    if (valid && !ok && remoteHost != null) _showConnection(_Phase.connected);
  }

  bool _matches(_Phase phase, SeatUserInfo host) =>
      valid && _phase == phase && host.liveID == _target;

  late final _listener = CoHostListener(
    onCoHostRequestAccepted: (to) {
      if (_matches(_Phase.inviting, to)) _showConnection(_Phase.joining);
    },
    onCoHostRequestRejected: (to) {
      if (_matches(_Phase.inviting, to)) {
        _showConnection(_Phase.idle, l.hostDeclined);
      }
    },
    onCoHostRequestCancelled: (from, _) {
      if (_matches(_Phase.incoming, from)) {
        _showConnection(_Phase.idle, l.hostCancelled);
      }
    },
    onCoHostRequestTimeout: (from, to) {
      if (_matches(_Phase.incoming, from) || _matches(_Phase.inviting, to)) {
        _showConnection(_Phase.idle, l.hostTimeout);
      }
    },
  );

  void _showConnection(_Phase phase, [String? notice]) {
    _phase = phase;
    if (phase == _Phase.idle) _target = '';
    message = notice;
    redraw();
  }

  void onHostDisconnected() {}

  @override
  void stopPanel() {
    state.connected.removeListener(_syncConnection);
    state.applicant.removeListener(_syncConnection);
    hosts.removeCoHostListener(_listener);
    if (remoteHost != null && _phase != _Phase.leaving) {
      hosts.exitHostConnection();
    } else if (_phase == _Phase.inviting) {
      hosts.cancelHostConnection(_target);
    } else if (_phase == _Phase.incoming && !busy) {
      hosts.rejectHostConnection(_target);
    }
    input.dispose();
  }

  Widget buildConnectedControls(String id) => HostActions(
    l.coHostDisconnect,
    enabled ? exitHostConnection : null,
    status: l.coHostConnected(id),
  );

  @override
  Widget build(BuildContext context) => buildControls([
    if (!busy)
      switch (_phase) {
        _Phase.idle => RoomEntry(
          input: input,
          label: l.coHostTarget,
          action: l.coHostInvite,
          joining: !enabled,
          onSubmit: requestHostConnection,
        ),
        _Phase.leaving => Text(l.roomFeatureWorking),
        _Phase.inviting => HostActions(
          l.coHostCancel,
          enabled ? cancelHostConnection : null,
          status: l.hostWaiting(_target),
        ),
        _Phase.incoming => HostActions(
          l.coHostAccept,
          enabled ? () => _respondToHost(true) : null,
          status: l.coHostInvited(_target),
          alternative: l.coHostReject,
          onAlternative: enabled ? () => _respondToHost(false) : null,
        ),
        _Phase.joining => Text(l.homeConnecting),
        _Phase.connected => buildConnectedControls(_target),
      },
  ]);
}
