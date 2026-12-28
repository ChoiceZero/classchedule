import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/class_block.dart';
import '../store/schedule_store.dart';
import '../store/settings_store.dart';
import '../util/device.dart';
import '../util/timetable_file.dart';
import 'failure_dialog.dart';

class ExportTile extends StatelessWidget {
  const ExportTile({super.key, required this.store});

  final ScheduleStore store;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.upload_file_rounded),
    title: Text(context.l10n.exportData),
    subtitle: Text(context.l10n.exportHint),
    onTap: () => _export(context, store),
  );
}

Future<void> _export(BuildContext context, ScheduleStore store) {
  final now = DateTime.now();
  final date = now.toIso8601String().split('T').first;
  return _saveFile(
    context,
    'classchedule-$date.json',
    encodeTimetable(store.classes, now),
    done: context.l10n.exportDone,
  );
}

/// Lets the user save [text] as a file and says how it went.
Future<void> _saveFile(
  BuildContext context,
  String name,
  String text, {
  required String done,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  try {
    if (await saveFile(name, text)) _say(messenger, done);
  } on PlatformException {
    await showFailure(navigator, l10n.exportFailed);
  }
}

class ImportTile extends StatelessWidget {
  const ImportTile({super.key, required this.store});

  final ScheduleStore store;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.download_rounded),
    title: Text(context.l10n.importData),
    subtitle: Text(context.l10n.importHint),
    onTap: () => _import(context, store),
  );
}

Future<void> _import(BuildContext context, ScheduleStore store) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  try {
    final text = await openFile();
    if (text == null) return;
    final classes = decodeTimetable(text);
    while (true) {
      if (!context.mounted) return;
      final seen = store.classes;
      final replace = seen.isEmpty
          ? true
          : await _askToReplace(context, classes, seen);
      if (replace == null) return;
      try {
        if (replace) {
          await store.replaceAll(classes, seen: seen);
          _say(messenger, l10n.importDone);
        } else {
          final skipped = await store.addAll(classes);
          _say(
            messenger,
            skipped == 0
                ? l10n.importDone
                : l10n.importSkipped(l10n.classCount(skipped)),
          );
        }
        return;
      } on TimetableChangedException {
        continue;
      }
    }
  } on TimetableFileException catch (error) {
    await showFailure(navigator, switch (error.problem) {
      TimetableFileProblem.wrongFile => l10n.importWrongFile,
      TimetableFileProblem.newerVersion => l10n.importNewer,
      TimetableFileProblem.damaged => l10n.importDamaged,
    });
  } on ScheduleSaveException {
    await showFailure(navigator, l10n.importFailed);
  } on PlatformException catch (error) {
    // No timetable is over the size limit.
    await showFailure(
      navigator,
      error.code == 'size' ? l10n.importWrongFile : l10n.importFailed,
    );
  }
}

/// True to replace the week, false to add to it, null to cancel.
Future<bool?> _askToReplace(
  BuildContext context,
  List<ClassBlock> classes,
  List<ClassBlock> mine,
) => showDialog<bool>(
  context: context,
  builder: (context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.importTitle),
      content: Text(
        l10n.importMessage(
          l10n.classCount(classes.length),
          l10n.classCount(mine.length),
          l10n.importAdd,
          l10n.importReplace,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.importReplace),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.importAdd),
        ),
      ],
    );
  },
);

class EraseTile extends StatelessWidget {
  const EraseTile({super.key, required this.store, required this.settings});

  final ScheduleStore store;
  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return ListTile(
      iconColor: color,
      textColor: color,
      leading: const Icon(Icons.delete_forever_rounded),
      title: Text(context.l10n.erase),
      subtitle: Text(context.l10n.eraseHint),
      onTap: () => _erase(context),
    );
  }

  Future<void> _erase(BuildContext context) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.delete_forever_rounded, color: scheme.error),
          title: Text(l10n.eraseTitle),
          content: Text(l10n.eraseMessage),
          actions: [
            // Leaves the dialog open, to delete after the export.
            TextButton(
              onPressed: () => _export(context, store),
              child: Text(l10n.exportData),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.eraseConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await store.eraseAll();
      settings.erased();
      if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
    } on ScheduleSaveException {
      await showFailure(navigator, l10n.eraseFailed);
    }
  }
}

/// Says that the saved timetable is damaged. Only for a store that has a
/// [ScheduleStore.damaged] copy.
class DamagedNotice extends StatelessWidget {
  const DamagedNotice({super.key, required this.store});

  final ScheduleStore store;

  Future<void> _discard(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final failed = context.l10n.settingFailed;
    try {
      await store.discardDamaged();
    } on ScheduleSaveException {
      await showFailure(navigator, failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: scheme.onErrorContainer,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Material(
        color: scheme.errorContainer,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(26),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.damagedTitle,
                style: Theme.of(context).textTheme.titleMediumEmphasized
                    ?.copyWith(color: scheme.onErrorContainer),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.damagedText(l10n.damagedDone),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onErrorContainer),
              ),
              const SizedBox(height: 4),
              Wrap(
                children: [
                  TextButton(
                    style: buttonStyle,
                    onPressed: () => _saveFile(
                      context,
                      'classchedule-damaged.json',
                      store.damaged!,
                      done: l10n.damagedSaved,
                    ),
                    child: Text(l10n.damagedSave),
                  ),
                  TextButton(
                    style: buttonStyle,
                    onPressed: () => _discard(context),
                    child: Text(l10n.damagedDone),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _say(ScaffoldMessengerState messenger, String message) {
  if (!messenger.mounted) return;
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}
