import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/l10n.dart';

/// Logo and app name on top of both tabs, with the way to the settings.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.onOpenSettings, this.action});

  final VoidCallback onOpenSettings;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: ShapeDecoration(
            color: scheme.primary,
            shape: MaterialShapeBorder(shape: MaterialShapes.cookie9Sided),
          ),
          child: Icon(
            Icons.calendar_view_week_rounded,
            color: scheme.onPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMediumEmphasized?.copyWith(
              color: scheme.onSurface,
            ),
          ),
        ),
        ?action,
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: context.l10n.settings,
          onPressed: onOpenSettings,
          icon: const Icon(Icons.settings_rounded),
        ),
      ],
    );
  }
}
