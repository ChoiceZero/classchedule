import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'store/schedule_store.dart';
import 'theme/app_theme.dart';

typedef Clock = DateTime Function();

class ClasscheduleApp extends StatelessWidget {
  const ClasscheduleApp({
    super.key,
    required this.store,
    this.clock = DateTime.now,
  });

  final ScheduleStore store;
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Classchedule',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: HomeShell(store: store, clock: clock),
    );
  }
}
