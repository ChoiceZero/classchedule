import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../store/schedule_store.dart';
import '../store/settings_store.dart';
import '../widgets/failure_dialog.dart';
import '../widgets/settings_group.dart';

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
                title: l10n.language,
                children: [LanguageTile(settings: settings)],
              ),
            ],
          ),
        );
      },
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
