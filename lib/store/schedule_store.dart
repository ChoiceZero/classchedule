import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/class_block.dart';
import '../models/sample_data.dart';
import '../models/schedule.dart';

/// Thrown when the timetable could not be written. The change that needed the
/// write was not applied, so the timetable on screen matches the saved one.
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
  Future<void> _lastChange = Future.value();
  int _replacements = 0;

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

  /// Adds [block], or replaces the class with its id. Returns the class that
  /// already takes its time, in which case nothing changes, or null once saved.
  Future<ClassBlock?> saveClass(ClassBlock block) => _inTurn(() async {
    final conflict = overlapFor(block);
    if (conflict != null) return conflict;
    final index = _classes.indexWhere((item) => item.id == block.id);
    final next = List<ClassBlock>.of(_classes);
    if (index >= 0) {
      next[index] = block;
    } else {
      next.add(block);
    }
    await _commit(next);
    return null;
  });

  Future<ClassBlock?> removeClass(String id) => _inTurn(() async {
    final index = _classes.indexWhere((item) => item.id == id);
    if (index < 0) return null;
    final removed = _classes[index];
    final next = List<ClassBlock>.of(_classes)..removeAt(index);
    await _commit(next);
    return removed;
  });

  /// Puts a removed class back. Returns the class that has taken its slot
  /// since, in which case nothing changes, or null once it is restored. A class
  /// from a week that is cleared or replaced before its turn stays gone.
  Future<ClassBlock?> restoreClass(ClassBlock block) {
    final week = _replacements;
    return _inTurn(() async {
      if (week != _replacements || byId(block.id) != null) return null;
      final conflict = overlapFor(block);
      if (conflict != null) return conflict;
      await _commit([..._classes, block]);
      return null;
    });
  }

  Future<void> replaceAll(Iterable<ClassBlock> blocks) {
    final next = List<ClassBlock>.of(blocks);
    return _inTurn(() async {
      await _commit(next);
      _replacements++;
    });
  }

  Future<void> clearAll() => replaceAll(const []);

  /// Runs [change] once the changes before it are saved or have failed.
  Future<T> _inTurn<T>(Future<T> Function() change) {
    final result = _lastChange.then((_) => change());
    _lastChange = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Saves [next], then shows it, so nobody acts on a week that may not be
  /// kept. Call it only from [_inTurn].
  Future<void> _commit(List<ClassBlock> next) async {
    if (!await _write(next)) throw const ScheduleSaveException();
    _classes = next;
    notifyListeners();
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
