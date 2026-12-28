import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/devices/device_capture.dart';
import '../../common/live_channel_state.dart';
import '../../common/ui/example_page.dart';
import '../../common/ui/form_body.dart';
import '../../common/ui/notice.dart';
import '../../common/ui/video_screen.dart';

class AudienceCoGuestPage extends StatefulWidget {
  const AudienceCoGuestPage({
    super.key,
    this.playerFactory,
    this.guests,
    this.seats,
    this.devices,
  });
  final AtomicPlayer Function()? playerFactory;
  final CoGuestStore? guests;
  final LiveSeatStore? seats;
  final DeviceStore? devices;

  @override
  State<AudienceCoGuestPage> createState() => _AudienceCoGuestPageState();
}

enum _Phase {
  ready,
  sending,
  waiting,
  cancelling,
  accepted,
  connected,
  leaving,
}

class _AudienceCoGuestPageState extends LiveChannelState<AudienceCoGuestPage>
    with DeviceCapture {
  late CoGuestStore guests;
  late LiveSeatStore seats;
  late GuestListener replies;
  late LiveSeatListener restrictions;
  _Phase phase = _Phase.ready;
  Timer? deadline;
  AtomicLiveWidget? video;

  @override
  bool get canCapture => super.canCapture && phase == _Phase.connected;
  @override
  DeviceStore get devices => widget.devices ?? super.devices;
  @override
  AtomicPlayer createPlayer() =>
      widget.playerFactory?.call() ?? super.createPlayer();

  SeatUserInfo? get localSeat => guests.coGuestState.connected.value
      .where(
        (seat) =>
            seat.userID == account.userId &&
            (seat.liveID.isEmpty || seat.liveID == liveId),
      )
      .firstOrNull;

  // The shared entry calls joinChannel without starting playback.
  @override
  void didJoinChannel(String liveId) {
    final channel = player;
    guests = widget.guests ?? CoGuestStore.create(liveId);
    seats = widget.seats ?? LiveSeatStore.create(liveId);
    bool awaiting() =>
        channel == player &&
        const {
          _Phase.sending,
          _Phase.waiting,
          _Phase.cancelling,
        }.contains(phase);
    replies = GuestListener(
      onGuestApplicationResponded: (accepted, _) {
        if (!awaiting()) return;
        if (!accepted) {
          _setPhase(_Phase.ready, l.coGuestRejected);
        } else if (phase != _Phase.cancelling) {
          _setPhase(_Phase.accepted);
        }
      },
      onGuestApplicationNoResponse: (reason) {
        if (awaiting()) {
          _setPhase(
            _Phase.ready,
            reason == NoResponseReason.timeout
                ? l.coGuestTimedOut
                : l.coGuestAlreadySeated,
          );
        }
      },
    );
    restrictions = LiveSeatListener(
      onLocalCameraClosedByAdmin: () {
        if (player == channel) _closeRestrictedDevice(Capture.camera);
      },
      onLocalMicrophoneClosedByAdmin: () {
        if (player == channel) _closeRestrictedDevice(Capture.microphone);
      },
    );
    guests.addGuestListener(replies);
    seats.addLiveSeatEventListener(restrictions);
    guests.coGuestState.connected.addListener(_handleLocalSeatChange);
    _setPhase(_Phase.ready);
    _handleLocalSeatChange();
  }

  void _setPhase(_Phase next, [String? message]) {
    phase = next;
    error = message;
    deadline?.cancel();
    final timeout = switch (next) {
      _Phase.sending || _Phase.waiting => l.coGuestTimedOut,
      _Phase.cancelling => l.coGuestCancelTimedOut,
      _Phase.accepted => l.coGuestSeatTimedOut,
      _Phase.leaving => l.coGuestDisconnectTimedOut,
      _ => null,
    };
    if (timeout != null) {
      deadline = Timer(
        Duration(seconds: next == _Phase.waiting ? 65 : 20),
        () => leaveChannel(timeout),
      );
    }
    redraw();
  }

  Future<void> applyForSeat() async {
    if (!foreground ||
        liveId == null ||
        phase != _Phase.ready ||
        localSeat != null) {
      return;
    }
    _setPhase(_Phase.sending);
    final request = deadline;
    try {
      final result = await guests.applyForSeat(seatIndex: -1, timeout: 60);
      if (request != deadline || phase != _Phase.sending) return;
      if (result.isSuccess) {
        _setPhase(_Phase.waiting);
      } else {
        _setPhase(
          _Phase.ready,
          l.coGuestApplyFailed(result.errorCode, result.errorMessage ?? ''),
        );
      }
    } catch (_) {
      if (request == deadline && phase == _Phase.sending) {
        _setPhase(_Phase.ready, l.commonError);
      }
    }
  }

  Future<void> cancelApplication() async {
    if (phase != _Phase.waiting) return;
    _setPhase(_Phase.cancelling);
    final request = deadline;
    try {
      final result = await guests.cancelApplication();
      if (request != deadline || phase != _Phase.cancelling) return;
      if (result.isSuccess) {
        _setPhase(_Phase.ready);
      } else {
        _setPhase(
          _Phase.waiting,
          l.coGuestCancelFailed(result.errorCode, result.errorMessage ?? ''),
        );
      }
    } catch (_) {
      if (request == deadline && phase == _Phase.cancelling) {
        _setPhase(_Phase.waiting, l.commonError);
      }
    }
  }

  Future<void> disconnect() async {
    if (phase == _Phase.leaving || localSeat == null) return;
    _setPhase(_Phase.leaving);
    final request = deadline;
    void fail(String reason) {
      if (request != deadline || phase != _Phase.leaving) return;
      if (video == null) {
        leaveChannel(reason);
      } else {
        _setPhase(_Phase.connected, reason);
        prepareDevices();
      }
    }

    try {
      final result = await guests.disconnect();
      // Keep the canvas until connected no longer contains us.
      if (!result.isSuccess) {
        fail(
          l.coGuestDisconnectFailed(
            result.errorCode,
            result.errorMessage ?? '',
          ),
        );
      }
    } catch (_) {
      fail(l.commonError);
    }
  }

  void _handleLocalSeatChange() {
    if (!active || liveId == null) return;
    if (localSeat == null) {
      if (phase == _Phase.connected || phase == _Phase.leaving) {
        _stopSeatMedia();
        _setPhase(
          _Phase.ready,
          phase == _Phase.connected ? l.coGuestRemovedByHost : null,
        );
      }
      return;
    }
    if (phase == _Phase.ready || phase == _Phase.cancelling) {
      // An approval raced cancellation. Never start capture for a stale request.
      disconnect();
    } else if (phase == _Phase.connected || phase == _Phase.leaving) {
      for (final kind in Capture.values) {
        if (!allowed(kind)) _closeRestrictedDevice(kind);
      }
      redraw();
    } else {
      _showSeatVideo();
    }
  }

  void _showSeatVideo() {
    final view = video = createLiveView(AtomicLiveViewType.playView);
    _setPhase(_Phase.connected);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (active && video == view && localSeat != null) _bindSeatVideo(view);
    });
  }

  void _bindSeatVideo(AtomicLiveWidget view) {
    player!.setView(view);
    claimDevices();
    wanted.removeWhere((kind) => !allowed(kind));
    keepAwake(foreground);
    if (!foreground) player!.setVolume(0);
    redraw();
    prepareDevices();
  }

  @override
  bool allowed(Capture kind) => kind == Capture.camera
      ? localSeat?.allowOpenCamera == true
      : localSeat?.allowOpenMicrophone == true;

  void _closeRestrictedDevice(Capture kind) {
    if (hasDevices && wanted.remove(kind)) stopCapture(kind);
  }

  @override
  Future<CompletionHandler> openLocalCamera() => devices.openLocalCamera(true);

  @override
  Future<CompletionHandler> openLocalMicrophone() =>
      devices.openLocalMicrophone();

  @override
  void suspendExample() {
    if (video == null) return;
    player?.setVolume(0);
    suspendDevices();
    keepAwake(false);
  }

  @override
  void resumeExample() {
    if (video == null) return;
    player?.setVolume(100);
    keepAwake(true);
    prepareDevices();
  }

  void _stopSeatMedia() {
    releaseDevices();
    clearCaptureErrors();
    video = null;
    if (active) keepAwake(false);
  }

  @override
  void willLeaveChannel() {
    deadline?.cancel();
    guests.coGuestState.connected.removeListener(_handleLocalSeatChange);
    guests.removeGuestListener(replies);
    seats.removeLiveSeatEventListener(restrictions);
    if (phase == _Phase.waiting || phase == _Phase.sending) {
      guests.cancelApplication();
    }
    if (phase == _Phase.connected || phase == _Phase.accepted) {
      guests.disconnect();
    }
    _stopSeatMedia();
    phase = _Phase.ready;
  }

  List<Widget> _buildSeatControls() {
    final (label, action) = switch (phase) {
      _Phase.ready => (l.coGuestApply, applyForSeat),
      _Phase.sending => (l.coGuestSending, null),
      _Phase.waiting => (l.coGuestCancel, cancelApplication),
      _Phase.cancelling => (l.coGuestCancelling, null),
      _Phase.accepted => (l.coGuestAccepted, null),
      _Phase.connected => (l.coGuestDisconnect, disconnect),
      _Phase.leaving => (l.coGuestDisconnecting, null),
    };
    return [
      if (phase == _Phase.waiting) Notice(l.coGuestWaiting),
      if (phase == _Phase.connected && hasDevices)
        for (final kind in Capture.values) captureSwitch(kind),
      ...captureFeedback(),
      if (error != null) Notice(error!, error: true),
      FilledButton(
        key: const Key('coGuest.seatAction'),
        onPressed: foreground ? action : null,
        child: Text(label),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final title = l.homeAudienceCoGuestTitle;
    if (video == null) {
      return ExamplePage(
        title: title,
        onBack: leave,
        body: liveId == null
            ? buildChannelEntry()
            : FormBody(children: _buildSeatControls()),
      );
    }
    return VideoScreen(
      title: title,
      video: video,
      onBack: leave,
      solid: solidPanel,
      panel: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _buildSeatControls(),
      ),
    );
  }
}
