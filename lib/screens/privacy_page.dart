import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// Shows the privacy file of the current language. The files only use
/// `#` titles, `##` headings and paragraphs.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacy)),
      body: FutureBuilder(
        // The bundle keeps the text, so a rebuild does not read it again.
        future: rootBundle.loadString(l10n.privacyFile),
        builder: (context, file) => SelectionArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              // The app bar already has the title.
              for (final part in (file.data ?? '').trim().split('\n\n').skip(1))
                if (part.startsWith('## '))
                  Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 8),
                    child: Semantics(
                      header: true,
                      child: Text(
                        part.substring(3),
                        style: textTheme.titleMediumEmphasized?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(part, style: textTheme.bodyLarge),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
