import 'package:flutter/material.dart';

import '../common/example_theme.dart';
import '../common/localization/app_localized.dart';
import 'app_coordinator.dart';
import 'example_list/example_list_page.dart';
import 'login/login_page.dart';
import 'login/profile_setup_page.dart';

class AtomicApiExampleApp extends StatefulWidget {
  const AtomicApiExampleApp({super.key, required this.account});
  final AppCoordinator account;
  @override
  State<AtomicApiExampleApp> createState() => _AtomicApiExampleAppState();
}

class _AtomicApiExampleAppState extends State<AtomicApiExampleApp> {
  @override
  void initState() {
    super.initState();
    widget.account.start();
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    return AccountScope(
      account: account,
      child: Builder(
        builder: (context) {
          final account = AccountScope.of(context);
          return MaterialApp(
            // Replacing this tree also removes any sheets when the account expires.
            key: ValueKey(account.session.value),
            debugShowCheckedModeBanner: false,
            theme: exampleTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            localeListResolutionCallback: resolveLocale,
            onGenerateTitle: (ctx) => ctx.l.homeTitle,
            home: switch (account.page) {
              AccountPage.login => const LoginPage(),
              AccountPage.profile => const ProfileSetupPage(),
              AccountPage.home => const ExampleListPage(),
            },
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    widget.account.dispose();
    super.dispose();
  }
}
