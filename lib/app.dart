import 'package:material_ui/material_ui.dart';

import 'l10n/l10n.dart';
import 'screens/home_shell.dart';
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
        return MaterialApp(
          title: 'Classchedule',
          debugShowCheckedModeBanner: false,
          locale: language == null ? null : Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: ThemeMode.system,
          home: HomeShell(store: store, settings: settings, clock: clock),
        );
      },
    );
  }
}
