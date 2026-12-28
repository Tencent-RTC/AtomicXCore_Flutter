import 'package:flutter/widgets.dart';

import 'app_coordinator.dart';

class AccountScope extends InheritedNotifier<AppCoordinator> {
  const AccountScope({super.key, required this.account, required super.child})
    : super(notifier: account);
  final AppCoordinator account;
  static AppCoordinator of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccountScope>()!.account;
  @override
  bool updateShouldNotify(AccountScope oldWidget) =>
      oldWidget.account != account;
}
