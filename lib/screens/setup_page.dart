import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/l10n.dart';
import '../models/sample_data.dart';
import '../store/schedule_store.dart';
import '../store/settings_store.dart';
import '../widgets/data_tiles.dart';
import '../widgets/failure_dialog.dart';
import '../widgets/settings_group.dart';
import 'settings_page.dart';

/// Shown until the first timetable is saved. That can be an empty one.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key, required this.store, required this.settings});

  final ScheduleStore store;
  final SettingsStore settings;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  bool _sample = true;

  Future<void> _start() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      await widget.store.replaceAll(_sample ? sampleWeekIn(l10n) : const []);
    } on ScheduleSaveException {
      await showFailure(navigator, l10n.setupFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final settings = widget.settings;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 12),
          children: [
            Center(
              child: Image.asset('assets/icon.png', width: 80, height: 80),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.setupTitle(appName),
              textAlign: TextAlign.center,
              style: textTheme.headlineMediumEmphasized,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.setupText,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            SettingsGroup(
              title: l10n.setupWeek,
              children: [
                RadioGroup<bool>(
                  groupValue: _sample,
                  onChanged: (value) => setState(() => _sample = value!),
                  child: Column(
                    children: [
                      RadioListTile<bool>(
                        value: true,
                        title: Text(l10n.setupSample),
                        subtitle: Text(l10n.setupSampleHint(sampleWeek.length)),
                      ),
                      RadioListTile<bool>(
                        value: false,
                        title: Text(l10n.setupEmpty),
                        subtitle: Text(l10n.setupEmptyHint),
                      ),
                    ],
                  ),
                ),
                // Saves the week, which ends the setup.
                ImportTile(store: widget.store),
              ],
            ),
            SettingsGroup(
              title: l10n.language,
              children: [LanguageTile(settings: settings)],
            ),
            SettingsGroup(
              title: l10n.appearance,
              children: [
                ThemePicker(settings: settings),
                PalettePicker(settings: settings),
              ],
            ),
            SettingsGroup(
              title: l10n.data,
              children: [CloudBackupTile(settings: settings)],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(onPressed: _start, child: Text(l10n.setupStart)),
        ),
      ),
    );
  }
}
