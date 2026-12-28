import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/l10n.dart';
import '../util/device.dart';
import '../widgets/link_tile.dart';
import '../widgets/settings_group.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key, required this.device});

  final DeviceInfo device;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.about)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Center(child: Image.asset('assets/icon.png', width: 96, height: 96)),
          const SizedBox(height: 14),
          Text(
            appName,
            textAlign: TextAlign.center,
            style: textTheme.headlineMediumEmphasized,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.aboutText,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Center(
            child: Tooltip(
              message: l10n.copyVersion,
              child: TextButton.icon(
                onPressed: () => _copyVersion(context),
                icon: const Icon(Icons.copy_rounded),
                label: Text(l10n.version(device.version)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SettingsGroup(
            title: l10n.links,
            children: [
              LinkTile(
                icon: Icons.code_rounded,
                title: l10n.sourceCode,
                url: repositoryUrl,
              ),
              LinkTile(
                icon: Icons.person_rounded,
                title: l10n.developer,
                subtitle: developerName,
                url: developerUrl,
              ),
              ListTile(
                leading: const Icon(Icons.balance_rounded),
                title: Text(l10n.licenses),
                subtitle: Text(l10n.licensesHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: appName,
                  applicationVersion: device.version,
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: l10n.support,
            children: const [
              LinkTile(
                icon: Icons.favorite_rounded,
                title: 'GitHub Sponsors',
                url: sponsorsUrl,
              ),
              LinkTile(
                icon: Icons.local_cafe_rounded,
                title: 'Buy Me a Coffee',
                url: buyMeACoffeeUrl,
              ),
            ],
          ),
          Text(
            l10n.madeWith('❤️'),
            semanticsLabel: l10n.madeWith(l10n.love),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyVersion(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = context.l10n.versionCopied;
    await Clipboard.setData(ClipboardData(text: '$appName ${device.version}'));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(copied)));
  }
}
