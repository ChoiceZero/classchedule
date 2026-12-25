import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/class_block.dart';
import '../models/sample_data.dart';
import '../models/schedule.dart';

/// Thrown when the timetable could not be written. The change that needed the
/// write has been undone, so the timetable on screen matches the saved one.
class ScheduleSaveException implements Exception {
  const ScheduleSaveException();

  @override
  String toString() => 'The timetable could not be saved.';
}

/// Owns the weekly timetable and keeps it in local preferences.
///
/// Every change throws a [ScheduleSaveException] when it can't be saved.
class ScheduleStore extends ChangeNotifier {
  ScheduleStore(this._prefs);

  static const String storageKey = 'classchedule.classes.v1';

  final SharedPreferences _prefs;
  List<ClassBlock> _classes = const [];

  List<ClassBlock> get classes => List.unmodifiable(_classes);

  bool get isEmpty => _classes.isEmpty;

  /// Loads saved classes. A first launch with no saved value gets the sample
  /// week; an explicitly emptied timetable stays empty.
  Future<void> load() async {
    final raw = _prefs.getString(storageKey);
    if (raw == null) {
      _classes = List.of(sampleWeek);
      // Without a saved copy the next launch only seeds the sample again.
      await _write(_classes);
      return;
    }
    _classes = _decode(raw);
  }

  ClassBlock? byId(String id) {
    for (final block in _classes) {
      if (block.id == id) return block;
    }
    return null;
  }

  /// The existing class that would collide with [draft], if any.
  ClassBlock? overlapFor(ClassBlock draft) {
    return overlappingClass(_classes, draft);
  }

  Future<void> saveClass(ClassBlock block) async {
    final index = _classes.indexWhere((item) => item.id == block.id);
    final next = List<ClassBlock>.of(_classes);
    if (index >= 0) {
      next[index] = block;
    } else {
      next.add(block);
    }
    await _commit(next);
  }

  Future<ClassBlock?> removeClass(String id) async {
    final index = _classes.indexWhere((item) => item.id == id);
    if (index < 0) return null;
    final removed = _classes[index];
    final next = List<ClassBlock>.of(_classes)..removeAt(index);
    await _commit(next);
    return removed;
  }

  /// Puts a removed class back. Returns the class that has taken its slot
  /// since, in which case nothing changes, or null once it is restored.
  Future<ClassBlock?> restoreClass(ClassBlock block) async {
    if (_classes.any((item) => item.id == block.id)) return null;
    final conflict = overlapFor(block);
    if (conflict != null) return conflict;
    await _commit([..._classes, block]);
    return null;
  }

  Future<void> replaceAll(Iterable<ClassBlock> blocks) async {
    await _commit(List<ClassBlock>.of(blocks));
  }

  Future<void> clearAll() => replaceAll(const []);

  /// Shows [next] at once and saves it. If the write fails, the timetable goes
  /// back to what it was, unless a newer change has replaced it meanwhile.
  Future<void> _commit(List<ClassBlock> next) async {
    final previous = _classes;
    _classes = next;
    notifyListeners();
    if (await _write(next)) return;
    if (identical(_classes, next)) {
      _classes = previous;
      notifyListeners();
    }
    throw const ScheduleSaveException();
  }

  Future<bool> _write(List<ClassBlock> classes) async {
    final encoded = jsonEncode([for (final block in classes) block.toJson()]);
    try {
      return await _prefs.setString(storageKey, encoded);
    } on Exception {
      return false;
    }
  }

  static List<ClassBlock> _decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final result = <ClassBlock>[];
      final seenIds = <String>{};
      for (final item in decoded) {
        final block = ClassBlock.tryParse(item);
        if (block != null && seenIds.add(block.id)) result.add(block);
      }
      return result;
    } on FormatException {
      return [];
    }
  }
}
