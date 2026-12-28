import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../util/device.dart';
import 'schedule_store.dart';

/// The user's settings, kept in local preferences.
///
/// Every change throws a [ScheduleSaveException] when it can't be saved. It
/// then lasts until the app restarts.
class SettingsStore extends ChangeNotifier {
  SettingsStore(this._prefs, {this.device = const DeviceInfo()});

  static const String languageKey = 'classchedule.language';
  static const String themeKey = 'classchedule.theme';
  static const String paletteKey = 'classchedule.palette';

  /// Read by BackupAgent.kt too.
  static const String cloudBackupKey = 'classchedule.cloudBackup';

  final SharedPreferences _prefs;
  final DeviceInfo device;

  /// Null follows the phone.
  String? get language {
    final code = _prefs.getString(languageKey);
    return languageNames.containsKey(code) ? code : null;
  }

  Future<void> setLanguage(String? code) => _write(languageKey, code ?? '');

  ThemeMode get themeMode =>
      ThemeMode.values.asNameMap()[_prefs.getString(themeKey)] ??
      ThemeMode.system;

  Future<void> setThemeMode(ThemeMode mode) => _write(themeKey, mode.name);

  AppPalette get palette {
    final saved = AppPalette.values.asNameMap()[_prefs.getString(paletteKey)];
    return palettes.contains(saved) ? saved! : AppPalette.teal;
  }

  /// The palettes this phone can show.
  List<AppPalette> get palettes => [
    for (final palette in AppPalette.values)
      if (seedOf(palette) != null) palette,
  ];

  Color? seedOf(AppPalette palette) => palette.seed ?? device.accent;

  Future<void> setPalette(AppPalette palette) =>
      _write(paletteKey, palette.name);

  bool get cloudBackup => _prefs.getString(cloudBackupKey) != 'off';

  Future<void> setCloudBackup(bool on) =>
      _write(cloudBackupKey, on ? 'on' : 'off');

  /// Shows the defaults again after [ScheduleStore.eraseAll].
  void erased() => notifyListeners();

  Future<void> _write(String key, String value) async {
    final write = _prefs.setString(key, value);
    notifyListeners();
    if (!await write) throw const ScheduleSaveException();
  }
}
