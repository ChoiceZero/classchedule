import 'dart:convert';

import '../models/class_block.dart';
import '../models/schedule.dart';

const String _app = 'classchedule';
const int _formatVersion = 1;

enum TimetableFileProblem { wrongFile, newerVersion, damaged }

class TimetableFileException implements Exception {
  const TimetableFileException(this.problem);

  final TimetableFileProblem problem;

  @override
  String toString() => 'Not a usable timetable file: ${problem.name}';
}

String encodeTimetable(List<ClassBlock> classes, DateTime now) =>
    const JsonEncoder.withIndent('  ').convert({
      'app': _app,
      'formatVersion': _formatVersion,
      'exportedAt': now.toUtc().toIso8601String(),
      'classes': classes,
    });

/// Reads an exported timetable. The file can come from anyone, so one wrong
/// class refuses all of it with a [TimetableFileException].
List<ClassBlock> decodeTimetable(String text) {
  final Object? file;
  try {
    file = jsonDecode(text);
  } on FormatException {
    throw const TimetableFileException(TimetableFileProblem.wrongFile);
  }
  if (file is! Map || file['app'] != _app) {
    throw const TimetableFileException(TimetableFileProblem.wrongFile);
  }
  const damaged = TimetableFileException(TimetableFileProblem.damaged);
  final version = file['formatVersion'];
  if (version is! int || version < 1) throw damaged;
  if (version > _formatVersion) {
    throw const TimetableFileException(TimetableFileProblem.newerVersion);
  }
  final items = file['classes'];
  if (items is! List) throw damaged;
  final classes = <ClassBlock>[];
  final ids = <String>{};
  for (final item in items) {
    final block = ClassBlock.tryParse(item);
    if (block == null ||
        !ids.add(block.id) ||
        overlappingClass(classes, block) != null) {
      throw damaged;
    }
    classes.add(block);
  }
  return classes;
}
