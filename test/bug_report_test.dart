import 'package:classchedule/util/bug_report.dart';
import 'package:classchedule/util/device.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a bug report has the last error but not its message', () {
    rememberError(
      const FormatException('Unexpected "Secret class"'),
      StackTrace.fromString('#0 f (package:classchedule/store/a.dart:12:3)'),
    );
    final uri = Uri.parse(
      bugReportUrl(const DeviceInfo(version: '1.2.3', android: '16')),
    );
    expect(uri.path, endsWith('/issues/new'));
    final body = uri.queryParameters['body']!;
    expect(body, contains('Version: 1.2.3\nAndroid: 16\n'));
    expect(
      body,
      contains('FormatException at package:classchedule/store/a.dart:12:3'),
    );
    expect(body, isNot(contains('Secret')));
  });
}
