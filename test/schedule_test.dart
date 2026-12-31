import 'dart:convert';

import 'package:classchedule/l10n/l10n.dart';
import 'package:classchedule/models/class_block.dart';
import 'package:classchedule/models/sample_data.dart';
import 'package:classchedule/models/schedule.dart';
import 'package:classchedule/store/schedule_store.dart';
import 'package:classchedule/util/format.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

ClassBlock block({
  String id = 'a',
  String name = 'Mathematics',
  int day = DateTime.monday,
  int start = 8 * 60,
  int duration = 50,
}) {
  return ClassBlock(
    id: id,
    name: name,
    day: day,
    startMinute: start,
    durationMinutes: duration,
  );
}

DateTime mon(int hour, int minute, [int second = 0, int millisecond = 0]) =>
    DateTime(2026, 12, 21, hour, minute, second, millisecond);

void main() {
  group('schedule status', () {
    final monday = [
      block(id: 'm1', name: 'Math', start: 8 * 60, duration: 50),
      block(id: 'm2', name: 'English', start: 9 * 60, duration: 50),
    ];

    test('class start is inclusive and end is exclusive', () {
      expect(activeClassAt(monday, mon(8, 0))?.id, 'm1');
      expect(activeClassAt(monday, mon(8, 49, 59))?.id, 'm1');
      expect(activeClassAt(monday, mon(8, 50))?.id, isNull);
      expect(activeClassAt(monday, mon(8, 49, 59, 999))?.id, 'm1');
      expect(activeClassAt(monday, mon(9, 0))?.id, 'm2');
    });

    test('ignores other weekdays', () {
      expect(activeClassAt(monday, DateTime(2026, 12, 22, 8, 10)), isNull);
    });

    test('in-class remaining and progress track the live clock', () {
      final status = ScheduleStatus.at(monday, mon(8, 20));
      expect(status.inClass, isTrue);
      expect(status.current?.name, 'Math');
      expect(status.next?.name, 'English');
      expect(status.remainingInClass, const Duration(minutes: 30));
      expect(status.remainingRest, isNull);
      expect(status.progress, closeTo(20 / 50, 0.0001));
    });

    test('progress ends at 1 when the clocks change during a class', () {
      // Only differs from a plain class where summer time starts this night,
      // for example with TZ=Europe/Madrid.
      final night = [block(day: DateTime.sunday, start: 60, duration: 180)];
      final start = DateTime(2027, 3, 28, 1);
      final end = DateTime(2027, 3, 28, 4);
      final half = start.add(end.difference(start) ~/ 2);
      final status = ScheduleStatus.at(night, half);
      expect(status.progress, closeTo(0.5, 0.0001));
    });

    test('rest between classes measures the gap and counts down to next', () {
      final status = ScheduleStatus.at(monday, mon(8, 55));
      expect(status.inClass, isFalse);
      expect(status.current, isNull);
      expect(status.remainingInClass, isNull);
      expect(status.next?.name, 'English');
      expect(status.remainingRest, const Duration(minutes: 5));
      // Previous class ended 8:50, next starts 9:00; 5 of 10 minutes elapsed.
      expect(status.progress, closeTo(0.5, 0.0001));
    });

    test('after the last class the next occurrence wraps to next week', () {
      final classes = [
        block(
          id: 'fri',
          name: 'History',
          day: DateTime.friday,
          start: 14 * 60,
          duration: 60,
        ),
        block(
          id: 'mon',
          name: 'Math',
          day: DateTime.monday,
          start: 8 * 60,
          duration: 50,
        ),
      ];
      final fridayAfternoon = DateTime(2026, 12, 25, 16, 0);
      final status = ScheduleStatus.at(classes, fridayAfternoon);
      expect(status.inClass, isFalse);
      expect(status.next?.id, 'mon');
      expect(status.nextStart, DateTime(2026, 12, 28, 8, 0));
      expect(status.remainingRest, const Duration(hours: 64));
      // Gap Fri 15:00 -> Mon 08:00 is 65 hours; 1 hour elapsed.
      expect(status.progress, closeTo(1 / 65, 0.0001));
    });

    test('weekend rest counts down to Monday', () {
      final classes = [
        block(
          id: 'fri',
          name: 'History',
          day: DateTime.friday,
          start: 14 * 60,
          duration: 60,
        ),
        block(
          id: 'mon',
          name: 'Math',
          day: DateTime.monday,
          start: 8 * 60,
          duration: 50,
        ),
      ];
      final saturdayNoon = DateTime(2026, 12, 26, 12, 0);
      final next = nextOccurrence(classes, saturdayNoon)!;
      expect(next.block.id, 'mon');
      expect(next.start, DateTime(2026, 12, 28, 8, 0));
      final status = ScheduleStatus.at(classes, saturdayNoon);
      expect(status.remainingRest, const Duration(hours: 44));
    });

    test('empty schedule has no current, next or progress', () {
      final status = ScheduleStatus.at(const [], mon(8, 10));
      expect(status.hasClasses, isFalse);
      expect(status.inClass, isFalse);
      expect(status.current, isNull);
      expect(status.next, isNull);
      expect(status.nextStart, isNull);
      expect(status.remainingInClass, isNull);
      expect(status.remainingRest, isNull);
      expect(status.progress, 0);
    });

    group('when the clocks change', () {
      final madrid =
          DateTime(2027, 3, 28, 4).difference(DateTime(2027, 3, 28, 1)) ==
              const Duration(hours: 2) &&
          DateTime(2027, 10, 31, 4).difference(DateTime(2027, 10, 31, 1)) ==
              const Duration(hours: 4);
      final skip = madrid ? false : 'needs TZ=Europe/Madrid';

      test('a class that starts in the skipped hour starts at the skip', () {
        final classes = [
          block(id: 'lost', day: DateTime.sunday, start: 135, duration: 15),
          block(id: 'half', day: DateTime.sunday, start: 150, duration: 60),
        ];
        final before = ScheduleStatus.at(classes, DateTime(2027, 3, 28, 1, 50));
        expect(before.current, isNull);
        expect(before.remainingRest, const Duration(minutes: 10));

        final during = ScheduleStatus.at(classes, DateTime(2027, 3, 28, 3, 15));
        expect(during.current?.id, 'half');
        expect(during.remainingInClass, const Duration(minutes: 15));
        expect(during.progress, closeTo(0.5, 0.0001));
        // Not the class that is already running, nor the one without time.
        expect(during.nextStart, DateTime(2027, 4, 4, 2, 15));
      }, skip: skip);

      test('a class in the repeated hour runs once', () {
        final classes = [block(day: DateTime.sunday, start: 150, duration: 30)];
        final start = DateTime(2027, 10, 31, 2, 30);
        for (final (minutes, active) in [
          (-1, false),
          (0, true),
          (40, true),
          (89, true),
          (90, false),
        ]) {
          final now = start.add(Duration(minutes: minutes));
          final status = ScheduleStatus.at(classes, now);
          expect(status.inClass, active, reason: '$minutes');
          expect(hasEnded(classes.single, now), minutes >= 90);
          if (active) {
            expect(status.progress, closeTo(minutes / 90, 0.0001));
          }
        }
      }, skip: skip);
    });
  });

  group('overlap detection', () {
    test('touching classes do not overlap', () {
      final existing = [block(id: 'a', start: 8 * 60, duration: 60)];
      expect(
        overlappingClass(existing, block(id: 'b', start: 9 * 60, duration: 30)),
        isNull,
      );
      expect(
        overlappingClass(existing, block(id: 'b', start: 7 * 60, duration: 60)),
        isNull,
      );
    });

    test('partial and containment overlaps are found', () {
      final existing = [
        block(id: 'a', name: 'Math', start: 9 * 60, duration: 60),
      ];
      expect(
        overlappingClass(
          existing,
          block(id: 'b', start: 8 * 60 + 30, duration: 40),
        )?.id,
        'a',
      );
      expect(
        overlappingClass(
          existing,
          block(id: 'b', start: 9 * 60 + 30, duration: 60),
        )?.id,
        'a',
      );
      expect(
        overlappingClass(
          existing,
          block(id: 'b', start: 9 * 60, duration: 60),
        )?.id,
        'a',
      );
    });

    test('a different day is not a conflict', () {
      final existing = [
        block(id: 'a', day: DateTime.monday, start: 9 * 60, duration: 60),
      ];
      expect(
        overlappingClass(
          existing,
          block(id: 'b', day: DateTime.tuesday, start: 9 * 60, duration: 60),
        ),
        isNull,
      );
    });
  });

  group('class block json', () {
    test('round trips valid entries', () {
      final original = block(
        id: 'x',
        name: 'Biology',
        day: DateTime.friday,
        start: 600,
        duration: 90,
      );
      final parsed = ClassBlock.tryParse(original.toJson());
      expect(parsed, original);
      final spaced = block(
        id: 'y',
        name: ' Biology ',
        day: DateTime.friday,
        start: 600,
        duration: 90,
      );
      expect(ClassBlock.tryParse(spaced.toJson())?.name, 'Biology');
    });

    test('rejects malformed and out-of-range entries', () {
      expect(ClassBlock.tryParse('nope'), isNull);
      expect(
        ClassBlock.tryParse({...block().toJson(), 'durationMinutes': 4}),
        isNull,
      );
      expect(
        ClassBlock.tryParse({...block().toJson(), 'durationMinutes': 301}),
        isNull,
      );
      expect(ClassBlock.tryParse({...block().toJson(), 'day': 8}), isNull);
      expect(
        ClassBlock.tryParse({...block().toJson(), 'startMinute': 1440}),
        isNull,
      );
      expect(
        ClassBlock.tryParse({
          ...block().toJson(),
          'startMinute': 1400,
          'durationMinutes': 50,
        }),
        isNull,
      );
      expect(ClassBlock.tryParse({...block().toJson(), 'name': '   '}), isNull);
      expect(
        ClassBlock.tryParse({...block().toJson(), 'name': 'a' * 41}),
        isNull,
      );
      // The editor counts an emoji as one character too.
      final emoji = block(name: '👩‍🔬' * 40);
      expect(ClassBlock.tryParse(emoji.toJson()), emoji);
    });
  });

  group('schedule store', () {
    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    test('the timetable is new until a first week is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = ScheduleStore(prefs);
      await store.load();
      expect(store.isNew, isTrue);
      await store.replaceAll(sampleWeek);
      expect(store.isNew, isFalse);

      final reloaded = ScheduleStore(prefs);
      await reloaded.load();
      expect(reloaded.isNew, isFalse);
      expect(reloaded.classes, sampleWeek);
    });

    test('save, remove, restore and reload round trip', () async {
      SharedPreferences.setMockInitialValues({ScheduleStore.storageKey: '[]'});
      final prefs = await SharedPreferences.getInstance();
      final store = ScheduleStore(prefs);
      await store.load();
      expect(store.classes, isEmpty);

      await store.saveClass(block(id: 'c1', name: 'Chemistry'));
      await store.saveClass(
        block(id: 'c2', name: 'Art', day: DateTime.tuesday),
      );
      await store.saveClass(block(id: 'c1', name: 'Chemistry II'));
      expect(store.classes.length, 2);
      expect(store.byId('c1')?.name, 'Chemistry II');

      final removed = store.byId('c2')!;
      await store.removeClass(removed);
      expect(store.classes.length, 1);

      await store.restoreClass(removed);
      expect(store.classes.length, 2);

      final reloaded = ScheduleStore(prefs);
      await reloaded.load();
      expect(reloaded.classes.length, 2);
      expect(reloaded.byId('c1')?.name, 'Chemistry II');
    });

    test(
      'clearing persists an empty week and does not reseed on reload',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = ScheduleStore(prefs);
        await store.load();
        await store.replaceAll(const []);
        expect(store.classes, isEmpty);

        final reloaded = ScheduleStore(prefs);
        await reloaded.load();
        expect(reloaded.classes, isEmpty);
      },
    );

    test('a class cannot come back into a slot that was taken', () async {
      SharedPreferences.setMockInitialValues({ScheduleStore.storageKey: '[]'});
      final store = ScheduleStore(await SharedPreferences.getInstance());
      await store.load();
      await store.saveClass(block(id: 'old'));
      final removed = store.byId('old')!;
      await store.removeClass(removed);
      await store.saveClass(block(id: 'new', name: 'Art'));

      expect((await store.restoreClass(removed))?.id, 'new');
      expect(store.classes.single.id, 'new');
      await store.removeClass(store.byId('new')!);
      expect(await store.restoreClass(removed), isNull);
      expect(store.classes.single.id, 'old');
    });

    test('corrupt json loads empty without throwing', () async {
      SharedPreferences.setMockInitialValues({
        ScheduleStore.storageKey: '{not json',
      });
      final prefs = await SharedPreferences.getInstance();
      final store = ScheduleStore(prefs);
      await store.load();
      expect(store.classes, isEmpty);
    });

    test('invalid entries and duplicate ids are dropped on load', () async {
      final raw = jsonEncode([
        block(id: 'ok', name: 'Math').toJson(),
        block(id: 'ok', name: 'Duplicate').toJson(),
        {...block(id: 'bad').toJson(), 'durationMinutes': 999},
        'garbage',
      ]);
      SharedPreferences.setMockInitialValues({ScheduleStore.storageKey: raw});
      final prefs = await SharedPreferences.getInstance();
      final store = ScheduleStore(prefs);
      await store.load();
      expect(store.classes.length, 1);
      expect(store.byId('ok')?.name, 'Math');
    });
  });

  group('formatting', () {
    final en = lookupAppLocalizations(const Locale('en'));
    // The app gets these from its localization delegates.
    setUpAll(initializeDateFormatting);

    test('time values wrap and respect 12/24 hour', () {
      expect(formatTimeValue(en, 8 * 60 + 5, use24Hour: true), '08:05');
      expect(formatTimeValue(en, 8 * 60 + 5, use24Hour: false), '8:05 AM');
      expect(formatTimeValue(en, 12 * 60 + 30, use24Hour: false), '12:30 PM');
      expect(formatTimeValue(en, 0, use24Hour: false), '12:00 AM');
      expect(formatTimeValue(en, 13 * 60 + 45, use24Hour: false), '1:45 PM');
    });

    test('durations and countdowns', () {
      expect(formatDuration(45), '45 min');
      expect(formatDuration(60), '1 h');
      expect(formatDuration(90), '1 h 30 min');
      expect(formatRemaining(en, const Duration(seconds: 10)), '1 min');
      expect(formatRemaining(en, const Duration(minutes: 42)), '42 min');
      expect(formatRemaining(en, const Duration(minutes: 65)), '1 h 05 min');
      expect(formatRemaining(en, const Duration(hours: 26)), '1 d 2 h');
      expect(formatCountdown(en, const Duration(seconds: 30)), 'in < 1 min');
      expect(formatCountdown(en, const Duration(minutes: 25)), 'in 25 min');
      expect(formatCountdown(en, Duration.zero), 'now');
    });

    test('live clock includes seconds', () {
      expect(
        formatClockValue(en, DateTime(2026, 12, 24, 8, 5, 7), use24Hour: true),
        '08:05:07',
      );
      expect(
        formatClockValue(en, DateTime(2026, 12, 24, 0, 5, 7), use24Hour: false),
        '12:05:07 AM',
      );
      expect(
        formatClockValue(
          en,
          DateTime(2026, 12, 24, 16, 45, 25),
          use24Hour: false,
        ),
        '4:45:25 PM',
      );
    });

    test('week range and day labels', () {
      final thursday = DateTime(2026, 12, 24, 10, 20);
      final weekStart = startOfWeek(thursday);
      expect(weekStart, DateTime(2026, 12, 21));
      expect(formatWeekRange(en, weekStart), 'Dec 21 – 27');
      final crossMonth = DateTime(2026, 12, 30);
      expect(formatWeekRange(en, startOfWeek(crossMonth)), 'Dec 28 – Jan 3');
      expect(formatLongDate(en, thursday), 'Thursday, December 24');
      expect(
        formatDayLabel(en, thursday, DateTime(2026, 12, 26)),
        'Saturday, Dec 26',
      );
      expect(
        formatDayLabel(en, thursday, DateTime(2026, 12, 27)),
        'Sunday, Dec 27',
      );
      expect(formatDayLabel(en, thursday, DateTime(2026, 12, 25)), 'Tomorrow');
    });
  });
}
