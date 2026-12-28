import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/ui/battle_countdown.dart';
import '../../common/ui/host_actions.dart';
import '../co_host/co_host_panel.dart';

class BattlePanel extends CoHostPanel {
  const BattlePanel(super.room, {super.key, super.hosts, this.battles});
  final BattleStore? battles;
  @override
  State<BattlePanel> createState() => _BattlePanelState();
}

enum _Battle { idle, sending, sent, incoming, starting, active, ending }

class _BattlePanelState extends CoHostPanelState<BattlePanel> {
  late final store = widget.battles ?? BattleStore.create(room.liveId);
  late final info = store.battleState.currentBattleInfo;
  late final users = store.battleState.battleUsers;
  late final changes = Listenable.merge([info, users, state.connected]);
  var phase = _Battle.idle;
  String battleID = '';

  @override
  void startPanel() {
    super.startPanel();
    store.addBattleListener(_listener);
    changes.addListener(_syncBattle);
    _syncBattle();
  }

  void _syncBattle() {
    final host = remoteHost;
    if (!valid || host == null) return;
    final current = info.value;
    if (current == null) {
      if (phase == _Battle.active || phase == _Battle.ending) _resetBattle();
      return;
    }
    if (phase == _Battle.ending || current.battleID.isEmpty) return;
    if (battleID.isNotEmpty && current.battleID != battleID) return;
    final ids = users.value.map((user) => user.userID);
    if (ids.contains(room.userId) && ids.contains(host.userID)) {
      battleID = current.battleID;
      phase = _Battle.active;
      message = error = null;
      redraw();
    }
  }

  Future<void> requestBattle(SeatUserInfo host) async {
    if (info.value != null || !enabled || phase != _Battle.idle) return;
    phase = _Battle.sending;
    late BattleRequestCompletionHandler result;
    final ok = await runRoomRequest(() async {
      result = await store.requestBattle(
        config: BattleConfig(duration: 60, needResponse: true),
        userIDList: [host.userID],
        timeout: 15,
      );
      return result;
    });
    if (!valid || phase != _Battle.sending) return;
    phase = _Battle.idle;
    if (ok) {
      final code = result.resultMap?[host.userID];
      final id = result.battleInfo?.battleID ?? '';
      if (code != null && code != 0) {
        error = l.battleFailed(code);
      } else if (code == null || id.isEmpty) {
        error = l.battleNoResult;
      } else {
        battleID = id;
        phase = _Battle.sent;
      }
    }
    redraw();
  }

  Future<CompletionHandler> cancelBattleRequest(String userID) =>
      store.cancelBattleRequest(battleID: battleID, userIDList: [userID]);

  Future<void> _handleBattleAction(bool accept) async {
    final host = remoteHost;
    if (!enabled || host == null) return;
    final id = battleID;
    final before = phase;
    if (before == _Battle.idle) {
      return accept ? requestBattle(host) : exitHostConnection();
    }
    if (before == _Battle.active && info.value?.battleID != id) return;
    final action = switch (before) {
      _Battle.sent => () => cancelBattleRequest(host.userID),
      _Battle.incoming =>
        () => accept ? store.acceptBattle(id) : store.rejectBattle(id),
      _Battle.active => () => store.exitBattle(id),
      _ => null,
    };
    if (action == null || !await runRoomRequest(action)) return;
    if (!valid || id != battleID || before != phase) return;
    phase = switch (before) {
      _Battle.active => _Battle.ending,
      _Battle.incoming when accept => _Battle.starting,
      _ => _Battle.idle,
    };
    if (phase == _Battle.idle) battleID = '';
  }

  late final _listener = BattleListener(
    onBattleRequestReceived: (id, from, to) {
      final host = remoteHost;
      if (!valid || host == null || phase != _Battle.idle || id.isEmpty) return;
      if (from.userID != host.userID || to.userID != room.userId) return;
      if (from.liveID.isNotEmpty && from.liveID != host.liveID) return;
      if (to.liveID.isNotEmpty && to.liveID != room.liveId) return;
      battleID = id;
      phase = _Battle.incoming;
      message = error = null;
      redraw();
    },
    onBattleRequestAccept: (id, _, _) {
      if (valid && id == battleID && phase == _Battle.sent) {
        phase = _Battle.starting;
        redraw();
      }
    },
    onBattleRequestReject: (id, _, _) => _finishInvitation(id, l.hostDeclined),
    onBattleRequestTimeout: (id, _, _) => _finishInvitation(id, l.hostTimeout),
    onBattleRequestCancelled: (id, _, _) =>
        _finishInvitation(id, l.hostCancelled),
  );

  void _finishInvitation(String id, String notice) {
    if (!valid || id.isEmpty || id != battleID) return;
    if (phase == _Battle.active || phase == _Battle.ending) return;
    _resetBattle();
    message = notice;
  }

  void _resetBattle() {
    phase = _Battle.idle;
    battleID = '';
    redraw();
  }

  @override
  void onHostDisconnected() => _resetBattle();

  @override
  void stopPanel() {
    changes.removeListener(_syncBattle);
    store.removeBattleListener(_listener);
    final host = remoteHost;
    if (!busy && host != null) {
      if (phase == _Battle.active) store.exitBattle(battleID);
      if (phase == _Battle.sent) cancelBattleRequest(host.userID);
      if (phase == _Battle.incoming) store.rejectBattle(battleID);
    }
    super.stopPanel();
  }

  @override
  Widget buildConnectedControls(String id) {
    final action = enabled ? () => _handleBattleAction(true) : null;
    final other = enabled ? () => _handleBattleAction(false) : null;
    if (phase == _Battle.active) {
      final battle = info.value!;
      final end = battle.endTime > 0
          ? battle.endTime
          : battle.startTime + battle.config.duration;
      return BattleCountdown(end, onEnd: action);
    }
    final connected = l.coHostConnected(id);
    final (status, label, alternative) = switch (phase) {
      _Battle.idle => (connected, l.battleStart, l.coHostDisconnect),
      _Battle.sent => (l.hostWaiting(id), l.battleCancel, null),
      _Battle.incoming => (l.battleInvited(id), l.battleAccept, l.coHostReject),
      _ => (l.roomFeatureWorking, null, null),
    };
    if (label == null) return Text(status);
    return HostActions(
      label,
      action,
      status: status,
      alternative: alternative,
      onAlternative: other,
    );
  }
}
