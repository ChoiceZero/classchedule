import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/class_block.dart';
import '../models/sample_data.dart';
import '../models/schedule.dart';

/// Owns the weekly timetable and keeps it in local preferences.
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
      await _persist();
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
    _classes = next;
    notifyListeners();
    await _persist();
  }

  Future<ClassBlock?> removeClass(String id) async {
    final index = _classes.indexWhere((item) => item.id == id);
    if (index < 0) return null;
    final removed = _classes[index];
    final next = List<ClassBlock>.of(_classes)..removeAt(index);
    _classes = next;
    notifyListeners();
    await _persist();
    return removed;
  }

  Future<void> restoreClass(ClassBlock block) async {
    if (_classes.any((item) => item.id == block.id)) return;
    _classes = [..._classes, block];
    notifyListeners();
    await _persist();
  }

  Future<void> replaceAll(Iterable<ClassBlock> blocks) async {
    _classes = List<ClassBlock>.of(blocks);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() => replaceAll(const []);

  Future<void> _persist() {
    final encoded = jsonEncode([for (final block in _classes) block.toJson()]);
    return _prefs.setString(storageKey, encoded);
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
