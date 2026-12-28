import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/class_block.dart';

/// 2024 started on a Monday, so its first days have the weekday numbers.
DateTime _dayOf(int weekday) => DateTime(2024, 1, weekday);

String weekdayName(AppLocalizations l10n, int weekday) =>
    toBeginningOfSentenceCase(
      DateFormat.EEEE(l10n.localeName).format(_dayOf(weekday)),
    );

String weekdayShortName(AppLocalizations l10n, int weekday) =>
    toBeginningOfSentenceCase(
      DateFormat.E(l10n.localeName).format(_dayOf(weekday)),
    );

/// Day and short month in the order of the language, e.g. "Dec 24".
String formatShortDate(AppLocalizations l10n, DateTime date) =>
    DateFormat.MMMd(l10n.localeName).format(date);

String twoDigits(int value) => value.toString().padLeft(2, '0');

/// Formats a minute-of-day. Values at or beyond midnight wrap around.
String formatTimeValue(
  AppLocalizations l10n,
  int minute, {
  required bool use24Hour,
}) {
  final wrapped = minute % ClassBlock.minutesPerDay;
  final hour24 = wrapped ~/ 60;
  final minutes = wrapped % 60;
  if (use24Hour) return '${twoDigits(hour24)}:${twoDigits(minutes)}';
  final suffix = _dayPeriod(l10n, hour24);
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$hour12:${twoDigits(minutes)} $suffix';
}

String _dayPeriod(AppLocalizations l10n, int hour24) =>
    DateFormat('a', l10n.localeName).format(DateTime(2024, 1, 1, hour24));

bool uses24HourClock(BuildContext context) =>
    MediaQuery.alwaysUse24HourFormatOf(context);

/// Live clock with seconds, e.g. "09:05:12" or "4:45:25 PM".
String formatClockValue(
  AppLocalizations l10n,
  DateTime time, {
  required bool use24Hour,
}) {
  final seconds = twoDigits(time.second);
  if (use24Hour) {
    return '${twoDigits(time.hour)}:${twoDigits(time.minute)}:$seconds';
  }
  final suffix = _dayPeriod(l10n, time.hour);
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour12:${twoDigits(time.minute)}:$seconds $suffix';
}

String formatTimeRange(BuildContext context, ClassBlock block) =>
    formatTimeRangeMinutes(context, block.startMinute, block.durationMinutes);

String formatTimeRangeMinutes(
  BuildContext context,
  int startMinute,
  int durationMinutes,
) {
  final use24 = uses24HourClock(context);
  return '${formatTimeValue(context.l10n, startMinute, use24Hour: use24)} – '
      '${formatTimeValue(context.l10n, startMinute + durationMinutes, use24Hour: use24)}';
}

/// Human duration for a whole number of minutes, e.g. "45 min", "1 h 30 min".
String formatDuration(int totalMinutes) {
  if (totalMinutes < 60) return '$totalMinutes min';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (minutes == 0) return '$hours h';
  return '$hours h ${twoDigits(minutes)} min';
}

int ceilMinutes(Duration duration) {
  if (duration <= Duration.zero) return 0;
  return math.max(
    1,
    (duration.inMilliseconds / Duration.millisecondsPerMinute).ceil(),
  );
}

/// Compact large countdown such as "42 min", "1 h 05 min" or "2 d 18 h".
String formatRemaining(AppLocalizations l10n, Duration duration) {
  final totalMinutes = math.max(1, ceilMinutes(duration));
  if (totalMinutes < 60) return '$totalMinutes min';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours < 24) {
    return minutes == 0 ? '$hours h' : '$hours h ${twoDigits(minutes)} min';
  }
  final days = hours ~/ 24;
  final extraHours = hours % 24;
  return extraHours == 0
      ? l10n.durationDays(days)
      : l10n.durationDaysHours(days, extraHours);
}

/// "in 25 min" for up-next pills.
String formatCountdown(AppLocalizations l10n, Duration duration) {
  if (duration <= Duration.zero) return l10n.countdownNow;
  if (duration.inSeconds < 60) return l10n.countdownIn('< 1 min');
  return l10n.countdownIn(formatRemaining(l10n, duration));
}

String formatWeekRange(AppLocalizations l10n, DateTime weekStart) {
  final weekEnd = DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
  final start = formatShortDate(l10n, weekStart);
  final end = formatShortDate(l10n, weekEnd);
  if (weekStart.month != weekEnd.month) return '$start – $end';
  return l10n.weekRangeSameMonth(
    '${weekStart.day}',
    start,
    '${weekEnd.day}',
    end,
  );
}

String formatLongDate(AppLocalizations l10n, DateTime date) =>
    toBeginningOfSentenceCase(
      DateFormat.MMMMEEEEd(l10n.localeName).format(date),
    );

String formatDayLabel(AppLocalizations l10n, DateTime now, DateTime target) {
  final diff = _calendarDayDifference(now, target);
  if (diff == 0) return l10n.today;
  if (diff == 1) return l10n.tomorrow;
  return '${weekdayName(l10n, target.weekday)}, '
      '${formatShortDate(l10n, target)}';
}

int _calendarDayDifference(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

/// Monday 00:00 of the week containing [day].
DateTime startOfWeek(DateTime day) {
  return DateTime(
    day.year,
    day.month,
    day.day - (day.weekday - DateTime.monday),
  );
}

DateTime dateForDayInWeek(DateTime weekStart, int weekday) {
  return DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day + (weekday - 1),
  );
}

/// Minutes since midnight, rounded down, for display in the live clock.
int minuteOf(DateTime time) => time.hour * 60 + time.minute;
