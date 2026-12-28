import 'package:flutter/material.dart';

import '../../advanced/audience_management/audience_management_panel.dart';
import '../../advanced/audio_effect/audio_effect_panel.dart';
import '../../advanced/background_music/background_music_panel.dart';
import '../../advanced/barrage/barrage_panel.dart';
import '../../advanced/basic_beauty/basic_beauty_page.dart';
import '../../advanced/co_host/co_host_panel.dart';
import '../../advanced/device_control/device_control_page.dart';
import '../../advanced/gift/gift_page.dart';
import '../../advanced/like/like_panel.dart';
import '../../advanced/live_statistics/live_statistics_panel.dart';
import '../../advanced/pk/battle_panel.dart';
import '../../basic/co_guest_audience/audience_co_guest_page.dart';
import '../../basic/co_guest_host/host_co_guest_management_panel.dart';
import '../../basic/live_list/live_list_page.dart';
import '../../basic/start_live/start_live_page.dart';
import '../../basic/watch_live/watch_live_page.dart';
import '../../common/example_symbol.dart';
import '../../common/example_theme.dart';
import '../../common/live_channel_page.dart';
import '../../common/localization/app_localized.dart';
import '../../common/ui/confirm.dart';
import '../../common/ui/notice.dart';
import '../../common/ui/page_title.dart';
import '../app_coordinator.dart';
import 'example_catalog.dart';

class ExampleListPage extends StatelessWidget {
  const ExampleListPage({super.key});

  void _openExample(BuildContext context, ExampleId id) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final page = switch (id) {
      ExampleId.startLive => const StartLivePage(),
      ExampleId.liveList => const LiveListPage(),
      ExampleId.watchLive => const WatchLivePage(),
      ExampleId.audienceCoGuest => const AudienceCoGuestPage(),
      ExampleId.hostCoGuestManagement => StartLivePage.feature(
        id,
        HostCoGuestManagementPanel.new,
      ),
      ExampleId.coHost => StartLivePage.feature(id, CoHostPanel.new),
      ExampleId.battle => StartLivePage.feature(id, BattlePanel.new),
      ExampleId.deviceControl => const DeviceControlPage(),
      ExampleId.basicBeauty => const BasicBeautyPage(),
      ExampleId.audioEffect => StartLivePage.feature(id, AudioEffectPanel.new),
      ExampleId.backgroundMusic => StartLivePage.feature(
        id,
        BackgroundMusicPanel.new,
      ),
      ExampleId.barrage => LiveChannelPage(id, BarragePanel.new),
      ExampleId.like => LiveChannelPage(id, LikePanel.new),
      ExampleId.gift => const GiftPage(),
      ExampleId.audienceManagement => StartLivePage.feature(
        id,
        AudienceManagementPanel.new,
      ),
      ExampleId.liveStatistics => StartLivePage.feature(
        id,
        LiveStatisticsPanel.new,
      ),
    };
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(name: id.id),
        builder: (_) => page,
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final l = context.l;
    final account = AccountScope.of(context);
    if (await confirmAction(
          context,
          l.loginLogOut,
          l.loginLogOutConfirmation,
          l.loginLogOut,
        ) &&
        context.mounted) {
      account.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final account = AccountScope.of(context);
    return Scaffold(
      backgroundColor: groupedBackground,
      appBar: AppBar(
        toolbarHeight: PageTitle.heightOf(context),
        title: PageTitle(l.homeTitle),
        actions: [
          IconButton(
            key: const Key('home.logout'),
            tooltip: l.loginLogOut,
            onPressed: account.busy ? null : () => _confirmLogout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (account.error case final e?)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Notice(e(l), error: true),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  ..._buildSection(
                    context,
                    l.homeBasic,
                    ExampleId.basic,
                    account.busy,
                  ),
                  ..._buildSection(
                    context,
                    l.homeAdvanced,
                    ExampleId.advanced,
                    account.busy,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l.homeCurrentAccount(account.userId),
                    textAlign: TextAlign.center,
                    style: formLabelStyle,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection(
    BuildContext context,
    String title,
    Iterable<ExampleId> examples,
    bool busy,
  ) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: secondaryLabel),
        ),
      ),
    ),
    Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final item in examples) ...[
            if (item != examples.first) const Divider(height: 1, indent: 64),
            _buildEntry(context, item, busy),
          ],
        ],
      ),
    ),
  ];

  Widget _buildEntry(BuildContext context, ExampleId item, bool busy) {
    final (title, description) = item.labels(context.l);
    return ListTile(
      key: ValueKey('home.${item.id}'),
      enabled: !busy,
      onTap: () => _openExample(context, item),
      leading: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xffeff4fc),
          borderRadius: BorderRadius.circular(10),
        ),
        child: switch (item) {
          ExampleId.coHost => const SymbolIcon(
            ExampleSymbol.link,
            color: accent,
            size: 21,
          ),
          ExampleId.battle => const SymbolIcon(
            ExampleSymbol.battle,
            color: accent,
            size: 21,
          ),
          _ => Image.asset(
            'assets/icons/example_${item.icon}.png',
            width: 21,
            height: 21,
            color: accent,
            excludeFromSemantics: true,
          ),
        },
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}
