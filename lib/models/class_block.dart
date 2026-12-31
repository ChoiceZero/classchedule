import 'dart:math';

import 'package:flutter/widgets.dart';

/// A single weekly class. Times are stored as minute offsets so the timetable
/// does not depend on a date or time zone.
@immutable
class ClassBlock {
  const ClassBlock({
    required this.id,
    required this.name,
    required this.day,
    required this.startMinute,
    required this.durationMinutes,
  });

  static const int minDuration = 5;
  static const int maxDuration = 300;

  /// In visible characters, as a text field counts them.
  static const int maxNameLength = 40;
  static const int minutesPerDay = 24 * 60;

  final String id;
  final String name;

  /// [DateTime.monday] (1) through [DateTime.sunday] (7).
  final int day;

  /// Minutes since midnight, 0 through 1439.
  final int startMinute;

  final int durationMinutes;

  int get endMinute => startMinute + durationMinutes;

  ClassBlock copyWith({
    String? id,
    String? name,
    int? day,
    int? startMinute,
    int? durationMinutes,
  }) {
    return ClassBlock(
      id: id ?? this.id,
      name: name ?? this.name,
      day: day ?? this.day,
      startMinute: startMinute ?? this.startMinute,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'day': day,
    'startMinute': startMinute,
    'durationMinutes': durationMinutes,
  };

  /// Returns null for malformed or out-of-range stored entries.
  static ClassBlock? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    final day = raw['day'];
    final start = raw['startMinute'];
    final duration = raw['durationMinutes'];
    if (id is! String || id.isEmpty) return null;
    if (name is! String) return null;
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.characters.length > maxNameLength) {
      return null;
    }
    if (day is! int || day < DateTime.monday || day > DateTime.sunday) {
      return null;
    }
    if (start is! int || start < 0 || start >= minutesPerDay) return null;
    if (duration is! int || duration < minDuration || duration > maxDuration) {
      return null;
    }
    if (start + duration > minutesPerDay) return null;
    return ClassBlock(
      id: id,
      name: trimmed,
      day: day,
      startMinute: start,
      durationMinutes: duration,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ClassBlock &&
        other.id == id &&
        other.name == name &&
        other.day == day &&
        other.startMinute == startMinute &&
        other.durationMinutes == durationMinutes;
  }

  @override
  int get hashCode => Object.hash(id, name, day, startMinute, durationMinutes);

  @override
  String toString() =>
      'ClassBlock($name, day $day, $startMinute+$durationMinutes)';
}

final Random _idRandom = Random();

/// Collision-resistant enough for a single-device local timetable.
String newClassId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = _idRandom.nextInt(0xFFFFFF).toRadixString(36).padLeft(4, '0');
  return 'c-$time-$noise';
}
