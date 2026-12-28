import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';

export '../../l10n/generated/app_localizations.dart';

extension AppLocalized on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

Locale resolveLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  for (final locale in preferred ?? const <Locale>[]) {
    if (locale.languageCode == 'en') return const Locale('en');
    if (locale.languageCode == 'zh' &&
        (locale.scriptCode == 'Hans' ||
            (locale.scriptCode == null &&
                !const ['TW', 'MO', 'HK'].contains(locale.countryCode)))) {
      return const Locale('zh');
    }
  }
  return const Locale('en');
}
