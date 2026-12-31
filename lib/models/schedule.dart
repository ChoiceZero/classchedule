import 'class_block.dart';

/// The live state of the weekly timetable at one instant.
class ScheduleStatus {
  const ScheduleStatus._({
    required this.now,
    required this.hasClasses,
    required this.current,
    required this.currentStart,
    required this.currentEnd,
    required this.next,
    required this.nextStart,
    required this.progress,
  });

  factory ScheduleStatus.at(Iterable<ClassBlock> classes, DateTime now) {
    final list = classes.toList(growable: false);
    final current = activeClassAt(list, now);
    final upcoming = nextOccurrence(list, now);

    final currentStart = current == null
        ? null
        : _occurrence(now, current.startMinute);
    final currentEnd = current == null
        ? null
        : _occurrence(now, current.endMinute);

    double progress;
    if (current != null) {
      // The real interval, which a clock change can make longer or shorter
      // than the class's length on the timetable.
      final totalMs = currentEnd!.difference(currentStart!).inMilliseconds;
      final elapsedMs = now.difference(currentStart).inMilliseconds;
      progress = totalMs <= 0 ? 0 : (elapsedMs / totalMs).clamp(0.0, 1.0);
    } else if (upcoming != null && list.isNotEmpty) {
      final previousEnd = _previousEnd(list, now);
      final totalMs = upcoming.start.difference(previousEnd).inMilliseconds;
      final elapsedMs = now.difference(previousEnd).inMilliseconds;
      progress = totalMs <= 0 ? 0 : (elapsedMs / totalMs).clamp(0.0, 1.0);
    } else {
      progress = 0;
    }

    return ScheduleStatus._(
      now: now,
      hasClasses: list.isNotEmpty,
      current: current,
      currentStart: currentStart,
      currentEnd: currentEnd,
      next: upcoming?.block,
      nextStart: upcoming?.start,
      progress: progress,
    );
  }

  final DateTime now;
  final bool hasClasses;
  final ClassBlock? current;
  final DateTime? currentStart;
  final DateTime? currentEnd;
  final ClassBlock? next;
  final DateTime? nextStart;

  /// 0..1 through the current class, or through the gap before [next].
  final double progress;

  bool get inClass => current != null;

  /// Time left in the current class. Null while resting.
  Duration? get remainingInClass {
    final c = current;
    final end = currentEnd;
    if (c == null || end == null) return null;
    return end.difference(now);
  }

  /// Time until [next]. Null while in class or with an empty timetable.
  Duration? get remainingRest {
    final start = nextStart;
    if (current != null || start == null) return null;
    return start.difference(now);
  }
}

/// The instant when the clocks of [day] show [minute]. If they skip it, the
/// instant of the skip.
DateTime _occurrence(DateTime day, int minute) {
  const step = Duration(minutes: 1);
  var time = DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);
  if ((time.hour * 60 + time.minute) != minute % ClassBlock.minutesPerDay) {
    // Dart moved it past the skip by as much as the clocks move.
    while (time.subtract(step).timeZoneOffset == time.timeZoneOffset) {
      time = time.subtract(step);
    }
  }
  return time;
}

/// The class that contains [now]. Start is inclusive, end is exclusive.
ClassBlock? activeClassAt(Iterable<ClassBlock> classes, DateTime now) {
  for (final block in classes) {
    if (block.day != now.weekday || hasEnded(block, now)) continue;
    if (!_occurrence(now, block.startMinute).isAfter(now)) return block;
  }
  return null;
}

/// Whether [block], a class of today, is over at [now].
bool hasEnded(ClassBlock block, DateTime now) =>
    !_occurrence(now, block.endMinute).isAfter(now);

/// The first occurrence strictly after [now], looking up to seven days ahead.
/// A weekly timetable never runs out of next classes unless it is empty.
({ClassBlock block, DateTime start})? nextOccurrence(
  Iterable<ClassBlock> classes,
  DateTime now,
) {
  ({ClassBlock block, DateTime start})? best;
  final list = classes.toList(growable: false);
  for (var offset = 0; offset <= 7; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    for (final block in list) {
      if (block.day != day.weekday) continue;
      final start = _occurrence(day, block.startMinute);
      if (!start.isAfter(now)) continue;
      if (best == null || start.isBefore(best.start)) {
        best = (block: block, start: start);
      }
    }
  }
  return best;
}

/// The latest class end at or before [now], looking up to seven days back.
DateTime _previousEnd(Iterable<ClassBlock> classes, DateTime now) {
  DateTime? best;
  final list = classes.toList(growable: false);
  for (var offset = 0; offset >= -7; offset--) {
    final day = DateTime(now.year, now.month, now.day + offset);
    for (final block in list) {
      if (block.day != day.weekday) continue;
      final end = _occurrence(day, block.endMinute);
      if (end.isAfter(now)) continue;
      if (best == null || end.isAfter(best)) best = end;
    }
  }
  // With at least one weekly class, the same class seven days back always
  // provides an end. This fallback only guards against future callers passing
  // an empty list.
  return best ?? now;
}

/// The first class in [candidate] that collides in time with an existing one.
ClassBlock? overlappingClass(
  Iterable<ClassBlock> classes,
  ClassBlock candidate,
) {
  for (final other in classes) {
    if (other.id == candidate.id) continue;
    if (other.day != candidate.day) continue;
    if (candidate.startMinute < other.endMinute &&
        other.startMinute < candidate.endMinute) {
      return other;
    }
  }
  return null;
}

/// Classes for one weekday, earliest first.
List<ClassBlock> classesOnDay(Iterable<ClassBlock> classes, int day) {
  final result = classes.where((block) => block.day == day).toList();
  result.sort((a, b) {
    final byStart = a.startMinute.compareTo(b.startMinute);
    return byStart != 0 ? byStart : a.name.compareTo(b.name);
  });
  return result;
}
