import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'screens/error_page.dart';
import 'store/schedule_store.dart';
import 'store/settings_store.dart';
import 'util/bug_report.dart';
import 'util/device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final showError = FlutterError.onError;
  FlutterError.onError = (details) {
    rememberError(details.exception, details.stack);
    showError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    rememberError(error, stack);
    // Not handled here, so it still reaches the log.
    return false;
  };
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'classchedule',
    ], await rootBundle.loadString('LICENSE'));
  });
  await _start();
}

Future<void> _start() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final store = ScheduleStore(prefs);
    await store.load();
    final settings = SettingsStore(prefs, device: await DeviceInfo.read());
    ErrorWidget.builder = (_) =>
        ErrorPage(language: settings.language, device: settings.device);
    runApp(ClasscheduleApp(store: store, settings: settings));
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    runApp(const ErrorPage(onRetry: _start));
  }
}
