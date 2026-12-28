import 'dart:convert';

import 'package:classchedule/models/class_block.dart';
import 'package:classchedule/models/sample_data.dart';
import 'package:classchedule/util/timetable_file.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime now = DateTime.utc(2026, 12, 28);

/// An export of the sample week after [change].
String changed(void Function(Map<String, dynamic> file) change) {
  final file =
      jsonDecode(encodeTimetable(sampleWeek, now)) as Map<String, dynamic>;
  change(file);
  return jsonEncode(file);
}

Matcher refuses(TimetableFileProblem problem) => throwsA(
  isA<TimetableFileException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  test('an exported timetable comes back the same', () {
    expect(decodeTimetable(encodeTimetable(sampleWeek, now)), sampleWeek);
    expect(decodeTimetable(encodeTimetable(const [], now)), isEmpty);
  });

  test('files of other apps are refused', () {
    for (final text in ['', 'hello', '[]', 'null', '{}', '{"app":"other"}']) {
      expect(
        () => decodeTimetable(text),
        refuses(TimetableFileProblem.wrongFile),
        reason: text,
      );
    }
  });

  test('a file from a newer version is refused', () {
    expect(
      () => decodeTimetable(changed((file) => file['formatVersion'] = 2)),
      refuses(TimetableFileProblem.newerVersion),
    );
  });

  test('one wrong class refuses the whole file', () {
    final first = sampleWeek.first;
    for (final (what, change)
        in <(String, void Function(Map<String, dynamic>))>[
          ('no version', (file) => file.remove('formatVersion')),
          ('no classes', (file) => file.remove('classes')),
          ('bad day', (file) => file['classes'][3]['day'] = 8),
          (
            'text as number',
            (file) => file['classes'][3]['startMinute'] = '480',
          ),
          ('same id', (file) => file['classes'][1]['id'] = first.id),
          (
            'overlap',
            (file) => (file['classes'] as List).add(
              ClassBlock(
                id: 'other',
                name: 'Other',
                day: first.day,
                startMinute: first.startMinute,
                durationMinutes: 5,
              ).toJson(),
            ),
          ),
        ]) {
      expect(
        () => decodeTimetable(changed(change)),
        refuses(TimetableFileProblem.damaged),
        reason: what,
      );
    }
  });
}
