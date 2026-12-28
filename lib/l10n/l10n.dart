import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Every language the app has, by its own name.
const Map<String, String> languageNames = {
  'en': 'English',
  'es': 'Español',
  'fr': 'Français',
  'de': 'Deutsch',
  'pt': 'Português',
};

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
