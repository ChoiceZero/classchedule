import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'store/schedule_store.dart';
import 'store/settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = ScheduleStore(prefs);
  await store.load();
  runApp(ClasscheduleApp(store: store, settings: SettingsStore(prefs)));
}
