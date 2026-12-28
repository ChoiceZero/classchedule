import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../widgets/settings_group.dart';

class TutorialsPage extends StatelessWidget {
  const TutorialsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tutorials)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          _Tutorial(
            title: l10n.tutorialClassTitle,
            steps: l10n.tutorialClassSteps(l10n.addClass),
            result: l10n.tutorialClassResult,
          ),
          _Tutorial(
            title: l10n.tutorialWeekTitle,
            steps: l10n.tutorialWeekSteps(l10n.clearAll),
            result: l10n.tutorialWeekResult,
          ),
          _Tutorial(
            title: l10n.tutorialNowTitle,
            steps: l10n.tutorialNowSteps(l10n.upNext),
            result: l10n.tutorialNowResult,
          ),
        ],
      ),
    );
  }
}

class _Tutorial extends StatelessWidget {
  const _Tutorial({
    required this.title,
    required this.steps,
    required this.result,
  });

  final String title;

  /// One step per line.
  final String steps;
  final String result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SettingsGroup(
      title: title,
      children: [
        for (final (index, step) in steps.split('\n').indexed)
          ListTile(
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Text('${index + 1}'),
            ),
            title: Text(step),
          ),
        ListTile(
          leading: Icon(Icons.check_circle_rounded, color: scheme.primary),
          title: Text(result),
        ),
      ],
    );
  }
}
