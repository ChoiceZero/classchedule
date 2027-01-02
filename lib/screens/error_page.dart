import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../util/bug_report.dart';
import '../util/device.dart';

/// Shown where a widget failed, or instead of the app when it can't start.
/// It needs nothing from the widgets around it, since those can be the problem.
class ErrorPage extends StatelessWidget {
  const ErrorPage({
    super.key,
    this.language,
    this.device = const DeviceInfo(),
    this.onRetry,
  });

  /// Null follows the phone.
  final String? language;
  final DeviceInfo device;

  /// Set when the app could not start.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final phone = WidgetsBinding.instance.platformDispatcher;
    final l10n = lookupAppLocalizations(
      // The same choice as MaterialApp makes.
      basicLocaleListResolution([
        if (language case final code?) Locale(code) else ...phone.locales,
      ], AppLocalizations.supportedLocales),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Theme(
        data: buildAppTheme(phone.platformBrightness),
        // Theme.of adds the text sizes.
        child: Builder(builder: (context) => _content(Theme.of(context), l10n)),
      ),
    );
  }

  Widget _content(ThemeData theme, AppLocalizations l10n) {
    final failedStart = onRetry != null;
    return Material(
      color: theme.colorScheme.surface,
      // The failed widget can have been a small one.
      child: Center(
        heightFactor: 1,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_rounded,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  failedStart ? l10n.startFailedTitle : l10n.crashTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLargeEmphasized,
                ),
                const SizedBox(height: 8),
                Text(
                  failedStart ? l10n.startFailedText : l10n.crashText,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                if (failedStart)
                  FilledButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
                TextButton(
                  onPressed: () => openUrl(bugReportUrl(device)),
                  child: Text(l10n.reportBug),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
