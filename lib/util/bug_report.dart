import '../app_info.dart';
import 'device.dart';

String? _lastError;

/// Remembers the kind and place of [error] for the next bug report. Not its
/// message, which can quote the timetable.
void rememberError(Object error, StackTrace? stack) {
  final place = RegExp(r'package:classchedule/[\w/]+\.dart(:\d+)*')
      .firstMatch('$stack')?[0];
  _lastError = '${error.runtimeType} at ${place ?? 'unknown place'}';
}

/// A new GitHub issue with everything but the user's own words filled in.
String bugReportUrl(DeviceInfo device) {
  final body =
      '''
**What happened?**


**What did you expect?**


**How can I see it too?**


---
Version: ${device.version}
Android: ${device.android}
Last error: ${_lastError ?? 'none'}
''';
  return '$repositoryUrl/issues/new'
      '?labels=bug&body=${Uri.encodeQueryComponent(body)}';
}
