import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../util/device.dart';
import 'failure_dialog.dart';

/// Opens [url] and says so if the phone can't.
Future<void> openLink(BuildContext context, String url) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final failed = context.l10n.linkFailed(url);
  if (!await openUrl(url)) await showFailure(navigator, failed);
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
