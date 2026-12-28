import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'live_room.dart';
import 'localization/app_localized.dart';
import 'ui/notice.dart';

export 'live_room.dart';

typedef PanelBuilder = Widget Function(LiveRoom room);

/// Shared display and cleanup hooks only. Stores and listeners belong to the feature.
abstract class LiveFeaturePanel extends StatefulWidget {
  const LiveFeaturePanel(this.room, {super.key});
  final LiveRoom room;
}

abstract class PanelState<T extends LiveFeaturePanel> extends State<T> {
  LiveRoom get room => widget.room;
  bool _closed = false;
  bool get valid => mounted && !_closed && room.active;
  bool get enabled => valid && room.available && !busy;
  bool busy = false;
  Timer? _timeout;
  String? error;
  String? message;
  late AppLocalizations l;
  bool _started = false;
  final _listeners = <Listenable>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    l = context.l;
    if (_started || !valid) return;
    _started = true;
    room.addListener(_handleRoomChange);
    startPanel();
  }

  void watch(Listenable state) {
    _listeners.add(state);
    state.addListener(redraw);
  }

  void redraw() {
    if (valid) setState(() {});
  }

  void startPanel();
  void availabilityChanged() {}
  void stopPanel() {}

  void _handleRoomChange() {
    if (!room.active) {
      _closePanel();
      return;
    }
    availabilityChanged();
    redraw();
  }

  Future<bool> runRoomRequest(
    Future<CompletionHandler> Function() action,
  ) async {
    if (!enabled) return false;
    busy = true;
    error = message = null;
    // A timeout retires this room. It cannot unlock overlapping operations.
    _timeout = Timer(const Duration(seconds: 20), () {
      if (valid && busy) room.retryStream?.call(l.roomFeatureTimedOut);
    });
    redraw();
    try {
      final result = await action();
      if (!valid) return false;
      if (!result.isSuccess) {
        error = l.roomFeatureFailed(
          result.errorCode,
          result.errorMessage ?? '',
        );
      }
      return result.isSuccess;
    } catch (_) {
      if (valid) error = l.commonError;
      return false;
    } finally {
      _timeout?.cancel();
      busy = false;
      redraw();
    }
  }

  Widget buildControls(
    List<Widget> children, {
    String? detail,
    Widget? table,
    double spacing = 6,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: spacing,
    children: [
      ...children,
      if (detail != null) Text(detail, style: const TextStyle(fontSize: 13)),
      if (busy) Notice(l.roomFeatureWorking),
      if (message != null) Notice(message!),
      if (error != null) Notice(error!, error: true),
      ?table,
    ],
  );

  void _closePanel() {
    if (_closed || !_started) return;
    _closed = true;
    _timeout?.cancel();
    room.removeListener(_handleRoomChange);
    for (final item in _listeners) {
      item.removeListener(redraw);
    }
    _listeners.clear();
    stopPanel();
  }

  @override
  void dispose() {
    _closePanel();
    super.dispose();
  }
}
