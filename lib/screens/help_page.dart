import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../util/device.dart';
import '../widgets/link_tile.dart';
import '../widgets/settings_group.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key, required this.device});

  final DeviceInfo device;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.help)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          SettingsGroup(
            children: [
              for (final (question, answer) in [
                (l10n.helpAddQ, l10n.helpAddA(l10n.addClass)),
                (l10n.helpSaveQ, l10n.helpSaveA),
                (l10n.helpUndoQ, l10n.helpUndoA(l10n.undo)),
                (l10n.helpColorsQ, l10n.helpColorsA(l10n.subjectMathematics)),
                (l10n.helpClockQ, l10n.helpClockA),
                (
                  l10n.helpDataQ,
                  l10n.helpDataA(
                    l10n.cloudBackup,
                    l10n.exportData,
                    l10n.importData,
                  ),
                ),
              ])
                ExpansionTile(
                  title: Text(question),
                  shape: const Border(),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(answer)],
                ),
            ],
          ),
          SettingsGroup(children: [ReportBugTile(device: device)]),
        ],
      ),
    );
  }
}
