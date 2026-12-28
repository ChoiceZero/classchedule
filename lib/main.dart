import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'store/schedule_store.dart';
import 'store/settings_store.dart';
import 'util/device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'classchedule',
    ], await rootBundle.loadString('LICENSE'));
  });
  final prefs = await SharedPreferences.getInstance();
  final store = ScheduleStore(prefs);
  await store.load();
  final settings = SettingsStore(prefs, device: await DeviceInfo.read());
  runApp(ClasscheduleApp(store: store, settings: settings));
}
