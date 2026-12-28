import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import 'schedule_store.dart';

/// The user's settings, kept in local preferences.
///
/// Every change throws a [ScheduleSaveException] when it can't be saved. It
/// then lasts until the app restarts.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs);

  static const String languageKey = 'classchedule.language';

  final SharedPreferences _prefs;

  /// Null follows the phone.
  String? get language {
    final code = _prefs.getString(languageKey);
    return languageNames.containsKey(code) ? code : null;
  }

  Future<void> setLanguage(String? code) => _write(languageKey, code ?? '');

  Future<void> _write(String key, String value) async {
    final write = _prefs.setString(key, value);
    notifyListeners();
    if (!await write) throw const ScheduleSaveException();
  }
}
