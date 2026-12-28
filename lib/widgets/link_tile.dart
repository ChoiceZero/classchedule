import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../util/bug_report.dart';
import '../util/device.dart';
import 'failure_dialog.dart';

/// Opens [url] and says so if the phone can't.
Future<void> openLink(BuildContext context, String url) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  // Without the query, which would fill the dialog.
  final failed = context.l10n.linkFailed(url.split('?').first);
  if (!await openUrl(url)) await showFailure(navigator, failed);
}

class ReportBugTile extends StatelessWidget {
  const ReportBugTile({super.key, required this.device});

  final DeviceInfo device;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.bug_report_rounded),
    title: Text(context.l10n.reportBug),
    subtitle: Text(context.l10n.reportBugHint),
    trailing: const Icon(Icons.open_in_new_rounded, size: 20),
    // Built on tap, so that it has the latest error.
    onTap: () => openLink(context, bugReportUrl(device)),
  );
}

/// A row that leaves the app for a web page.
class LinkTile extends StatelessWidget {
  const LinkTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.url,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle ?? url.replaceFirst('https://', '')),
      trailing: const Icon(Icons.open_in_new_rounded, size: 20),
      onTap: () => openLink(context, url),
    );
  }
}
