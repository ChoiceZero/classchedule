import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/class_block.dart';

const List<String> weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> weekdayShortNames = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> monthShortNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> monthLongNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String twoDigits(int value) => value.toString().padLeft(2, '0');

/// Formats a minute-of-day. Values at or beyond midnight wrap around.
String formatTimeValue(int minute, {required bool use24Hour}) {
  final wrapped = minute % ClassBlock.minutesPerDay;
  final hour24 = wrapped ~/ 60;
  final minutes = wrapped % 60;
  if (use24Hour) return '${twoDigits(hour24)}:${twoDigits(minutes)}';
  final suffix = hour24 < 12 ? 'AM' : 'PM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$hour12:${twoDigits(minutes)} $suffix';
}

bool uses24HourClock(BuildContext context) =>
    MediaQuery.alwaysUse24HourFormatOf(context);

String formatTime(BuildContext context, int minute) {
  return formatTimeValue(minute, use24Hour: uses24HourClock(context));
}

/// Live clock with seconds, e.g. "09:05:12" or "4:45:25 PM".
String formatClockValue(DateTime time, {required bool use24Hour}) {
  final seconds = twoDigits(time.second);
  if (use24Hour) {
    return '${twoDigits(time.hour)}:${twoDigits(time.minute)}:$seconds';
  }
  final suffix = time.hour < 12 ? 'AM' : 'PM';
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour12:${twoDigits(time.minute)}:$seconds $suffix';
}

String formatTimeRange(BuildContext context, ClassBlock block) {
  final use24 = uses24HourClock(context);
  return '${formatTimeValue(block.startMinute, use24Hour: use24)} – '
      '${formatTimeValue(block.endMinute, use24Hour: use24)}';
}

String formatTimeRangeMinutes(
  BuildContext context,
  int startMinute,
  int durationMinutes,
) {
  final use24 = uses24HourClock(context);
  return '${formatTimeValue(startMinute, use24Hour: use24)} – '
      '${formatTimeValue(startMinute + durationMinutes, use24Hour: use24)}';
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
String formatRemaining(Duration duration) {
  final totalMinutes = math.max(1, ceilMinutes(duration));
  if (totalMinutes < 60) return '$totalMinutes min';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours < 24) {
    return minutes == 0 ? '$hours h' : '$hours h ${twoDigits(minutes)} min';
  }
  final days = hours ~/ 24;
  final extraHours = hours % 24;
  return extraHours == 0 ? '$days d' : '$days d $extraHours h';
}

/// "in 25 min" for up-next pills.
String formatCountdown(Duration duration) {
  if (duration <= Duration.zero) return 'now';
  if (duration.inSeconds < 60) return 'in < 1 min';
  return 'in ${formatRemaining(duration)}';
}

/// Whole-minute countdown used on the class card chips ("Now", "Done").
String formatShortRemaining(Duration duration) {
  final minutes = ceilMinutes(duration);
  if (minutes <= 0) return '< 1 min';
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours h' : '$hours h ${twoDigits(rest)} min';
}

String formatWeekRange(DateTime weekStart) {
  final weekEnd = DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
  final startMonth = monthShortNames[weekStart.month - 1];
  final endMonth = monthShortNames[weekEnd.month - 1];
  if (weekStart.month == weekEnd.month) {
    return '$startMonth ${weekStart.day} – ${weekEnd.day}';
  }
  return '$startMonth ${weekStart.day} – $endMonth ${weekEnd.day}';
}

String formatLongDate(DateTime date) {
  return '${weekdayNames[date.weekday - 1]}, '
      '${monthLongNames[date.month - 1]} ${date.day}';
}

String formatDayLabel(DateTime now, DateTime target) {
  final diff = _calendarDayDifference(now, target);
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  return '${weekdayNames[target.weekday - 1]}, '
      '${monthShortNames[target.month - 1]} ${target.day}';
}

String formatDayAndTime(
  DateTime now,
  DateTime target, {
  required bool use24Hour,
}) {
  return '${formatDayLabel(now, target)} · '
      '${formatTimeValue(target.hour * 60 + target.minute, use24Hour: use24Hour)}';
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
