import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/l10n.dart';
import '../store/schedule_store.dart';
import '../store/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/data_tiles.dart';
import '../widgets/failure_dialog.dart';
import '../widgets/link_tile.dart';
import '../widgets/settings_group.dart';
import 'about_page.dart';
import 'help_page.dart';
import 'privacy_page.dart';
import 'tutorials_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store, required this.settings});

  final ScheduleStore store;
  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final l10n = context.l10n;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.settings)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              SettingsGroup(
                title: l10n.appearance,
                children: [
                  ThemePicker(settings: settings),
                  PalettePicker(settings: settings),
                ],
              ),
              SettingsGroup(
                title: l10n.language,
                children: [LanguageTile(settings: settings)],
              ),
              SettingsGroup(
                title: l10n.data,
                children: [
                  CloudBackupTile(settings: settings),
                  ExportTile(store: store),
                  ImportTile(store: store),
                  EraseTile(store: store, settings: settings),
                ],
              ),
              SettingsGroup(
                title: appName,
                children: [
                  _PageTile(
                    icon: Icons.help_rounded,
                    title: l10n.help,
                    page: HelpPage(device: settings.device),
                  ),
                  _PageTile(
                    icon: Icons.school_rounded,
                    title: l10n.tutorials,
                    page: const TutorialsPage(),
                  ),
                  ReportBugTile(device: settings.device),
                  _PageTile(
                    icon: Icons.privacy_tip_rounded,
                    title: l10n.privacy,
                    page: const PrivacyPage(),
                  ),
                  _PageTile(
                    icon: Icons.info_rounded,
                    title: l10n.about,
                    page: AboutPage(device: settings.device),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.icon,
    required this.title,
    required this.page,
  });

  final IconData icon;
  final String title;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => page)),
    );
  }
}

/// Saves a setting and says so if that fails.
Future<void> saveSetting(BuildContext context, Future<void> change) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final failed = context.l10n.settingFailed;
  try {
    await change;
  } on ScheduleSaveException {
    await showFailure(navigator, failed);
  }
}

class LanguageTile extends StatelessWidget {
  const LanguageTile({super.key, required this.settings});

  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      leading: const Icon(Icons.translate_rounded),
      title: Text(l10n.language),
      subtitle: Text(languageNames[settings.language] ?? l10n.followSystem),
      onTap: () => _choose(context),
    );
  }

  Future<void> _choose(BuildContext context) async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.language),
        children: [
          for (final entry in {
            '': context.l10n.followSystem,
            ...languageNames,
          }.entries)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(entry.value),
              selected: entry.key == (settings.language ?? ''),
              trailing: entry.key == (settings.language ?? '')
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(context).pop(entry.key),
            ),
        ],
      ),
    );
    if (code == null || !context.mounted) return;
    await saveSetting(
      context,
      settings.setLanguage(code.isEmpty ? null : code),
    );
  }
}

class CloudBackupTile extends StatelessWidget {
  const CloudBackupTile({super.key, required this.settings});

  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final on = settings.cloudBackup;
    return SwitchListTile(
      secondary: Icon(on ? Icons.cloud_done_rounded : Icons.cloud_off_rounded),
      title: Text(l10n.cloudBackup),
      subtitle: Text(on ? l10n.cloudBackupOn : l10n.cloudBackupOff),
      value: on,
      onChanged: (value) =>
          saveSetting(context, settings.setCloudBackup(value)),
    );
  }
}

class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key, required this.settings});

  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PickerRow(
      title: l10n.theme,
      children: [
        for (final (mode, label, icon) in [
          (ThemeMode.system, l10n.themeSystem, Icons.brightness_auto_rounded),
          (ThemeMode.light, l10n.themeLight, Icons.light_mode_rounded),
          (ThemeMode.dark, l10n.themeDark, Icons.dark_mode_rounded),
        ])
          ChoiceChip(
            avatar: Icon(icon),
            label: Text(label),
            selected: settings.themeMode == mode,
            onSelected: (_) =>
                saveSetting(context, settings.setThemeMode(mode)),
          ),
      ],
    );
  }
}

class PalettePicker extends StatelessWidget {
  const PalettePicker({super.key, required this.settings});

  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PickerRow(
      title: l10n.colors,
      children: [
        for (final palette in settings.palettes)
          ChoiceChip(
            avatar: Icon(
              palette == AppPalette.wallpaper
                  ? Icons.wallpaper_rounded
                  : Icons.circle,
              // The app color of this palette, so it stays readable in the dark.
              color: ColorScheme.fromSeed(
                seedColor: settings.seedOf(palette)!,
                brightness: Theme.of(context).brightness,
              ).primary,
            ),
            label: Text(switch (palette) {
              AppPalette.teal => l10n.paletteTeal,
              AppPalette.blue => l10n.paletteBlue,
              AppPalette.violet => l10n.paletteViolet,
              AppPalette.rose => l10n.paletteRose,
              AppPalette.orange => l10n.paletteOrange,
              AppPalette.green => l10n.paletteGreen,
              AppPalette.wallpaper => l10n.paletteWallpaper,
            }),
            selected: settings.palette == palette,
            onSelected: (_) =>
                saveSetting(context, settings.setPalette(palette)),
          ),
      ],
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmallEmphasized),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}
