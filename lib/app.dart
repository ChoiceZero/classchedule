import 'package:material_ui/material_ui.dart';

import 'app_info.dart';
import 'l10n/l10n.dart';
import 'screens/home_shell.dart';
import 'screens/setup_page.dart';
import 'store/schedule_store.dart';
import 'store/settings_store.dart';
import 'theme/app_theme.dart';

typedef Clock = DateTime Function();

class ClasscheduleApp extends StatelessWidget {
  const ClasscheduleApp({
    super.key,
    required this.store,
    required this.settings,
    this.clock = DateTime.now,
  });

  final ScheduleStore store;
  final SettingsStore settings;
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final language = settings.language;
        final seed = settings.seedOf(settings.palette)!;
        return MaterialApp(
          title: appName,
          debugShowCheckedModeBanner: false,
          locale: language == null ? null : Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: buildAppTheme(Brightness.light, seed: seed),
          darkTheme: buildAppTheme(Brightness.dark, seed: seed),
          themeMode: settings.themeMode,
          home: ListenableBuilder(
            listenable: store,
            builder: (context, _) => store.isNew
                ? SetupPage(store: store, settings: settings)
                : HomeShell(store: store, settings: settings, clock: clock),
          ),
        );
      },
    );
  }
}
