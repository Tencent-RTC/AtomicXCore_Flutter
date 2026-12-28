import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../app/example_list/example_catalog.dart';
import '../../basic/start_live/start_live_page.dart';
import '../../common/live_channel_page.dart';
import '../../common/live_feature_panel.dart';
import '../../common/ui/gift_menu.dart';

class GiftPage extends StatefulWidget {
  const GiftPage({super.key});
  @override
  State<GiftPage> createState() => _GiftPageState();
}

class _GiftPageState extends State<GiftPage> {
  bool hosting = false;
  @override
  Widget build(BuildContext context) => hosting
      ? StartLivePage.feature(ExampleId.gift, GiftPanel.new)
      : LiveChannelPage(
          ExampleId.gift,
          GiftPanel.new,
          onHost: () => setState(() => hosting = true),
        );
}

class GiftPanel extends LiveFeaturePanel {
  const GiftPanel(super.room, {super.key, this.store});
  final GiftStore? store;

  @override
  State<GiftPanel> createState() => _GiftPanelState();
}

class _GiftPanelState extends PanelState<GiftPanel> {
  late final store = widget.store ?? GiftStore.create(room.liveId);
  bool get hosting => room.pusher != null;
  GiftState get state => store.giftState;
  String? selectedId;
  bool catalogReady = false;

  @override
  void startPanel() {
    store.setLanguage(l.localeName == 'zh' ? 'zh-CN' : 'en');
    if (hosting) {
      store.addGiftListener(listener);
    } else {
      watch(state.usableGifts);
      watch(state.isGiftEnabled);
      _refreshUsableGifts();
    }
  }

  @override
  void availabilityChanged() {
    if (!hosting && !catalogReady && error == null) _refreshUsableGifts();
  }

  late final listener = GiftListener(
    onReceiveGiftWithReceiver: (id, gift, count, sender, receiver) {
      if (!valid || id != room.liveId) return;
      final recipient = receiver?.userID ?? '';
      if (recipient.isNotEmpty && recipient != room.userId) return;
      final name = sender.userName.isEmpty ? sender.userID : sender.userName;
      message = l.giftReceived(name, gift.name, count);
      redraw();
    },
  );

  @override
  void stopPanel() {
    if (hosting) store.removeGiftListener(listener);
  }

  Future<void> _refreshUsableGifts() async {
    if (!enabled) return;
    catalogReady = false;
    final loaded = await runRoomRequest(store.refreshUsableGifts);
    if (valid) setState(() => catalogReady = loaded);
  }

  Gift? get selected {
    final gifts = state.usableGifts.value
        .expand((category) => category.giftList)
        .where((gift) => gift.giftID.isNotEmpty);
    return gifts.where((gift) => gift.giftID == selectedId).firstOrNull ??
        gifts.firstOrNull;
  }

  Future<void> _sendGift(String id) async {
    if (!enabled ||
        !catalogReady ||
        !state.isGiftEnabled.value ||
        selected?.giftID != id) {
      return;
    }
    // Omitting receiver sends one gift to this room's host.
    final sent = await runRoomRequest(
      () => store.sendGift(giftID: id, count: 1),
    );
    if (valid && sent) setState(() => message = l.giftSent);
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) return const SizedBox.shrink();
    if (hosting) {
      return buildControls([], detail: message == null ? l.giftWaiting : null);
    }
    final gift = selected;
    if (!catalogReady || gift == null) {
      return buildControls([
        if (!busy)
          TextButton(
            key: const Key('gift.retry'),
            onPressed: enabled ? _refreshUsableGifts : null,
            child: Text(l.commonRetry),
          ),
      ], detail: catalogReady ? l.giftEmpty : null);
    }
    final allowed = state.isGiftEnabled.value;
    return buildControls([
      GiftMenu(
        selectedId: gift.giftID,
        selection: l.giftOption(gift.name, gift.coins),
        groups: [
          for (final category in state.usableGifts.value)
            (
              category.name,
              {
                for (final item in category.giftList)
                  if (item.giftID.isNotEmpty)
                    item.giftID: l.giftOption(item.name, item.coins),
              },
            ),
        ],
        onSelected: enabled
            ? (id) {
                if (enabled) setState(() => selectedId = id);
              }
            : null,
      ),
      FilledButton(
        key: const Key('gift.send'),
        onPressed: enabled && allowed ? () => _sendGift(gift.giftID) : null,
        child: Text(l.giftSend),
      ),
    ], detail: allowed ? null : l.giftDisabled);
  }
}
