import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

/// Passed to a panel only after the SDK has confirmed this live room.
/// Closing the room notifies its panel synchronously, before stopPush / leaveChannel.
class LiveRoom extends ChangeNotifier {
  LiveRoom({
    required this.liveId,
    required this.userId,
    this.retryStream,
    this.pusher,
  });
  final String liveId, userId;
  final AtomicPusher? pusher;
  final ValueChanged<String>? retryStream;
  bool active = true;
  bool available = false;
  bool foreground = true;
  bool headphones = false;
  int routeLosses = 0;

  void updateAvailability({
    required bool connected,
    required bool foreground,
    bool headphones = false,
    bool removed = false,
  }) {
    if (!active) return;
    final enabled = connected && foreground;
    if (!removed &&
        available == enabled &&
        this.foreground == foreground &&
        this.headphones == headphones) {
      return;
    }
    this.foreground = foreground;
    this.headphones = headphones;
    if (removed) routeLosses++;
    available = enabled;
    notifyListeners();
  }

  void close() {
    if (!active) return;
    active = available = false;
    notifyListeners();
  }
}
