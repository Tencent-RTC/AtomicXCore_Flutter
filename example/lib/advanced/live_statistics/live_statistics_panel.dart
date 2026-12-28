import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_feature_panel.dart';
import '../../common/ui/metrics_table.dart';

class LiveStatisticsPanel extends LiveFeaturePanel {
  const LiveStatisticsPanel(
    super.room, {
    super.key,
    this.devices,
    this.summary,
  });
  final DeviceState? devices;
  final LiveSummaryStore? summary;
  @override
  State<LiveStatisticsPanel> createState() => _LiveStatisticsPanelState();
}

class _LiveStatisticsPanelState extends PanelState<LiveStatisticsPanel> {
  late final push = room.pusher!.state;
  late final devices = widget.devices ?? DeviceStore.shared.state;
  late final summary = (widget.summary ?? LiveSummaryStore.create(room.liveId))
      .liveSummaryState
      .summaryData;

  @override
  void startPanel() {
    watch(push.networkState);
    watch(push.pusherInfo);
    watch(push.statistics);
    watch(push.totalViewerCount);
    watch(devices.cameraStatus);
    watch(devices.microphoneStatus);
    watch(summary);
  }

  @override
  Widget build(BuildContext context) {
    if (!valid || push.pusherInfo.value.liveID != room.liveId) {
      return const SizedBox.shrink();
    }
    final network = push.networkState.value;
    final stats = push.statistics.value;
    final connection = switch (network) {
      PusherConnectState.connected => l.statisticsConnected,
      PusherConnectState.connecting => l.startLiveReconnecting,
      PusherConnectState.disconnected => l.statisticsDisconnected,
    };
    // All zeros before the first sample. Zero loss or bitrate after sampling is valid.
    final sampled =
        network == PusherConnectState.connected &&
        (stats.videoWidth > 0 ||
            stats.audioBitrate > 0 ||
            stats.rtt > 0 ||
            stats.packetLossRate > 0);
    final video =
        sampled &&
        devices.cameraStatus.value == DeviceStatus.on &&
        stats.videoWidth > 0 &&
        stats.videoHeight > 0;
    final audio = sampled && devices.microphoneStatus.value == DeviceStatus.on;
    final data = summary.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        MetricsTable(connection, {
          l.statisticsVideoSize: video
              ? '${stats.videoWidth} × ${stats.videoHeight}'
              : null,
          l.statisticsFPS: video ? stats.videoFps : null,
          l.statisticsVideoBitrate: video ? stats.videoBitrate : null,
          l.statisticsAudioBitrate: audio ? stats.audioBitrate : null,
          l.statisticsRTT: sampled ? stats.rtt : null,
          l.statisticsPacketLoss: sampled ? stats.packetLossRate : null,
        }),
        MetricsTable(l.statisticsLive, {
          l.audienceTitle: data.totalViewers,
          l.summaryTotalViewers: push.totalViewerCount.value,
          l.summaryLikesReceived: data.totalLikesReceived,
          l.summaryGiftsReceived: data.totalGiftsSent,
          l.summaryMessageCount: data.totalMessageSent,
        }),
      ],
    );
  }
}
