import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// Says that a change failed. Not a snackbar: that would replace an Undo that
/// still works.
Future<void> showFailure(NavigatorState navigator, String message) async {
  if (!navigator.mounted) return;
  await showDialog<void>(
    context: navigator.context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.ok),
        ),
      ],
    ),
  );
}
