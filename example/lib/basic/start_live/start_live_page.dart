import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../app/example_list/example_catalog.dart';
import '../../common/devices/camera_preview_state.dart';
import '../../common/live_feature_panel.dart';
import '../../common/live_id.dart';
import '../../common/ui/confirm.dart';
import '../../common/ui/notice.dart';

class StartLivePage extends CameraPreviewPage {
  const StartLivePage({super.key, super.pusher, super.devices})
    : example = ExampleId.startLive,
      panel = null;
  const StartLivePage.feature(
    this.example,
    this.panel, {
    super.key,
    super.pusher,
    super.devices,
  });
  final ExampleId example;
  final PanelBuilder? panel;
  @override
  State<StartLivePage> createState() => _StartLivePageState();
}

class _StartLivePageState extends CameraPreviewState<StartLivePage> {
  late final liveId = hostLiveId(account.userId);
  PusherListener? listener;
  LiveRoom? room;
  Timer? timeout;
  String? error;
  bool get automatic => widget.panel != null;
  bool get pushing => listener != null;
  bool get audioFeature =>
      widget.example == ExampleId.audioEffect ||
      widget.example == ExampleId.backgroundMusic;
  @override
  bool get usesAudioFocus => audioFeature;

  @override
  void captureChanged() {
    super.captureChanged();
    onActive();
  }

  @override
  void onActive() {
    if (automatic && resumed) startPush();
  }

  void startPush() {
    if (!prepared || pushing || ready.isEmpty) return;
    error = null;
    final view = preview;
    void handleEnded(String detail) {
      if (view != preview) return;
      final fallback = room == null
          ? l.startLiveConnectionFailed
          : l.startLiveConnectionEnded;
      stopPush(detail.isEmpty ? fallback : detail, ended: true);
    }

    listener = PusherListener(
      pusherError: (code, detail) {
        if (view != preview || !pushing || code == PusherCode.ok) return;
        final reason = l.startLiveStartFailed(code.value, detail);
        if (room == null && code != PusherCode.errorUpdateConfigRequestFailed) {
          // The engine already stops a failed start request.
          handleEnded(reason);
        } else {
          setState(() => error = reason);
        }
      },
      kickedOut: (_, detail) => handleEnded(detail),
      liveEnded: (_, _) => handleEnded(''),
    );
    pusher.addListener(listener);
    pusher.state.networkState.addListener(updateRoomAvailability);
    pusher.state.pusherInfo.addListener(updateRoomAvailability);
    timeout = Timer(
      const Duration(seconds: 25),
      () => stopPush(l.startLiveStartTimedOut),
    );
    pusher.startPush(
      PusherInfo(liveID: liveId, liveName: l.startLiveDefaultTitle),
    );
    redraw();
  }

  @override
  void updateRoomAvailability({bool removed = false}) {
    if (!pushing) return;
    final state = pusher.state;
    final connected =
        state.pusherInfo.value.liveID == liveId &&
        state.networkState.value == PusherConnectState.connected;
    if (connected && room == null) {
      timeout?.cancel();
      room = LiveRoom(
        liveId: liveId,
        userId: account.userId,
        pusher: pusher,
        retryStream: stopPush,
      );
    }
    keepAwake(connected && foreground);
    room?.updateAvailability(
      connected: connected,
      foreground: foreground,
      headphones: headphones,
      removed: removed,
    );
    redraw();
  }

  void stopPush(String? reason, {bool ended = false}) {
    error = reason;
    timeout?.cancel();
    room?.close();
    room = null;
    if (pushing) {
      pusher.removeListener(listener);
      listener = null;
      pusher.state.networkState.removeListener(updateRoomAvailability);
      pusher.state.pusherInfo.removeListener(updateRoomAvailability);
      if (!ended) pusher.stopPush();
    }
    stopPreview();
    if (active) {
      closeSheets();
      keepAwake(false);
      redraw();
    }
  }

  Future<void> _confirmExit() async {
    if (!active || route?.isCurrent != true) return;
    if (automatic || !pushing) return leave();
    if (await confirmHostExit(context, starting: room == null) && pushing) {
      leave();
    }
  }

  @override
  void resumeExample() {
    if (preview != null || error == null) super.resumeExample();
  }

  @override
  void disposeExample() => stopPush(null);

  void _retryPreview() {
    error = null;
    stopPreview();
    startPreview();
  }

  @override
  Widget build(BuildContext context) {
    final retry = !pushing && (error != null || prepared && ready.isEmpty);
    return buildPreview(
      widget.example.labels(l).$1,
      [
        if (!audioFeature)
          SelectableText(
            l.hostRoom(liveId),
            key: const Key('startLive.liveID'),
            textAlign: TextAlign.center,
          ),
        if (error != null) Notice(error!, error: true),
        if (retry)
          FilledButton(onPressed: _retryPreview, child: Text(l.commonRetry))
        else if (pushing && room == null)
          Notice(l.homeConnecting, center: true)
        else if (!automatic)
          FilledButton(
            key: const Key('startLive.start'),
            onPressed: pushing
                ? _confirmExit
                : prepared && ready.isNotEmpty
                ? startPush
                : null,
            child: Text(pushing ? l.startLiveEnd : l.startLiveStart),
          )
        else if (room != null)
          KeyedSubtree(key: ObjectKey(room), child: widget.panel!(room!)),
      ],
      onBack: _confirmExit,
      confirmBack: pushing && !automatic,
      showLive: room != null,
    );
  }
}
