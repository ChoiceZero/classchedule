import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/class_block.dart';
import '../models/schedule.dart';

/// Thrown when the timetable could not be written. The change that needed the
/// write was not applied, so the timetable on screen matches the saved one.
class ScheduleSaveException implements Exception {
  const ScheduleSaveException();

  @override
  String toString() => 'The timetable could not be saved.';
}

/// Thrown when a change is about a class or week that is no longer as the user
/// saw it, for example because the week was replaced meanwhile.
class TimetableChangedException implements Exception {
  const TimetableChangedException();

  @override
  String toString() => 'The timetable has changed meanwhile.';
}

/// Owns the weekly timetable and keeps it in local preferences.
///
/// Every change throws a [ScheduleSaveException] when it can't be saved.
class ScheduleStore extends ChangeNotifier {
  ScheduleStore(this._prefs);

  static const String storageKey = 'classchedule.classes.v1';

  /// The saved timetable as it was when a part of it could not be read.
  static const String damagedKey = 'classchedule.damaged';

  final SharedPreferences _prefs;
  List<ClassBlock> _classes = const [];
  Future<void> _lastChange = Future.value();

  /// Classes removed from the current week, which can still come back.
  final Set<ClassBlock> _removed = {};

  List<ClassBlock> get classes => List.unmodifiable(_classes);

  bool get isEmpty => _classes.isEmpty;

  /// Whether the user has not chosen a first week yet. An emptied timetable is
  /// not new.
  bool get isNew => _isNew;
  bool _isNew = false;

  /// The saved timetable that could not be read completely, or null.
  String? get damaged => _damaged;
  String? _damaged;

  Future<void> load() async {
    final raw = _prefs.getString(storageKey);
    _isNew = raw == null;
    _damaged = _prefs.getString(damagedKey);
    if (raw == null) return;
    final (classes, complete) = _decode(raw);
    _classes = classes;
    if (complete) return;
    _damaged = raw;
    // The next change overwrites the timetable, but not this copy.
    try {
      await _prefs.setString(damagedKey, raw);
    } on Exception {
      // The original is still saved, so the next launch tries again.
    }
  }

  /// Forgets [damaged] and keeps the classes that could be read.
  Future<void> discardDamaged() => _inTurn(() async {
    await _commit(_classes);
    if (!await _prefs.remove(damagedKey)) throw const ScheduleSaveException();
    _damaged = null;
    notifyListeners();
  });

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
  /// Throws a [TimetableChangedException] if [edited], the class as the user opened
  /// it, is not in the timetable any more.
  Future<ClassBlock?> saveClass(ClassBlock block, {ClassBlock? edited}) =>
      _inTurn(() async {
        if (edited != null) _requireUnchanged(edited);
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

  /// Removes [block]. Throws a [TimetableChangedException] if it is not in the
  /// timetable any more.
  Future<void> removeClass(ClassBlock block) => _inTurn(() async {
    _requireUnchanged(block);
    await _commit([
      for (final item in _classes)
        if (item != block) item,
    ]);
    _removed.add(block);
  });

  /// Puts a removed class back. Returns the class that has taken its slot
  /// since, in which case nothing changes, or null once it is restored. Throws
  /// a [TimetableChangedException] if its week was cleared or replaced.
  Future<ClassBlock?> restoreClass(ClassBlock block) => _inTurn(() async {
    if (!_removed.contains(block)) throw const TimetableChangedException();
    final conflict = overlapFor(block);
    if (conflict != null) return conflict;
    await _commit([..._classes, block]);
    _removed.remove(block);
    return null;
  });

  void _requireUnchanged(ClassBlock block) {
    if (byId(block.id) != block) throw const TimetableChangedException();
  }

  /// Replaces the whole week. Throws a [TimetableChangedException] if [seen],
  /// the week the user agreed to replace, is not the current one any more.
  Future<void> replaceAll(
    Iterable<ClassBlock> blocks, {
    List<ClassBlock>? seen,
  }) {
    final next = List<ClassBlock>.of(blocks);
    return _inTurn(() async {
      if (seen != null && !listEquals(seen, _classes)) {
        throw const TimetableChangedException();
      }
      await _commit(next);
      _removed.clear();
    });
  }

  Future<void> clearAll() => replaceAll(const []);

  /// Adds [blocks] as new classes. Returns how many were left out because
  /// their time is taken.
  Future<int> addAll(List<ClassBlock> blocks) => _inTurn(() async {
    final next = List<ClassBlock>.of(_classes);
    for (final block in blocks) {
      final added = block.copyWith(id: newClassId());
      if (overlappingClass(next, added) == null) next.add(added);
    }
    final skipped = _classes.length + blocks.length - next.length;
    if (skipped < blocks.length) await _commit(next);
    return skipped;
  });

  /// Deletes everything the app has saved, the settings too.
  Future<void> eraseAll() => _inTurn(() async {
    if (!await _prefs.clear()) throw const ScheduleSaveException();
    _classes = const [];
    _isNew = true;
    _damaged = null;
    _removed.clear();
    notifyListeners();
  });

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
    _isNew = false;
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

  /// The classes in [raw], and whether that is all of them.
  static (List<ClassBlock>, bool complete) _decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return ([], false);
      final result = <ClassBlock>[];
      final seenIds = <String>{};
      for (final item in decoded) {
        final block = ClassBlock.tryParse(item);
        if (block != null && seenIds.add(block.id)) result.add(block);
      }
      return (result, result.length == decoded.length);
    } on FormatException {
      return ([], false);
    }
  }
}
