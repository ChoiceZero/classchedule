import '../l10n/l10n.dart';
import 'class_block.dart';

/// The example week with class names in the language of [l10n].
List<ClassBlock> sampleWeekIn(AppLocalizations l10n) {
  final names = {
    'Mathematics': l10n.subjectMathematics,
    'English': l10n.subjectEnglish,
    'Biology': l10n.subjectBiology,
    'History': l10n.subjectHistory,
    'Art': l10n.subjectArt,
    'Physics': l10n.subjectPhysics,
    'Spanish': l10n.subjectSpanish,
    'Computer Science': l10n.subjectComputerScience,
    'Physical Education': l10n.subjectPhysicalEducation,
    'Chemistry': l10n.subjectChemistry,
    'Music': l10n.subjectMusic,
    'Geography': l10n.subjectGeography,
  };
  return [
    for (final block in sampleWeek) block.copyWith(name: names[block.name]!),
  ];
}

/// A realistic example week, used on first launch and by "Load sample week".
const List<ClassBlock> sampleWeek = [
  // Monday
  ClassBlock(
    id: 'sample-mon-math',
    name: 'Mathematics',
    day: DateTime.monday,
    startMinute: 8 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-mon-english',
    name: 'English',
    day: DateTime.monday,
    startMinute: 9 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-mon-biology',
    name: 'Biology',
    day: DateTime.monday,
    startMinute: 10 * 60,
    durationMinutes: 90,
  ),
  ClassBlock(
    id: 'sample-mon-history',
    name: 'History',
    day: DateTime.monday,
    startMinute: 11 * 60 + 45,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-mon-art',
    name: 'Art',
    day: DateTime.monday,
    startMinute: 12 * 60 + 45,
    durationMinutes: 90,
  ),

  // Tuesday
  ClassBlock(
    id: 'sample-tue-physics',
    name: 'Physics',
    day: DateTime.tuesday,
    startMinute: 8 * 60 + 15,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-tue-math',
    name: 'Mathematics',
    day: DateTime.tuesday,
    startMinute: 9 * 60 + 15,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-tue-english',
    name: 'English',
    day: DateTime.tuesday,
    startMinute: 10 * 60 + 15,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-tue-spanish',
    name: 'Spanish',
    day: DateTime.tuesday,
    startMinute: 11 * 60 + 15,
    durationMinutes: 45,
  ),
  ClassBlock(
    id: 'sample-tue-cs',
    name: 'Computer Science',
    day: DateTime.tuesday,
    startMinute: 12 * 60 + 15,
    durationMinutes: 90,
  ),
  ClassBlock(
    id: 'sample-tue-pe',
    name: 'Physical Education',
    day: DateTime.tuesday,
    startMinute: 13 * 60 + 55,
    durationMinutes: 60,
  ),

  // Wednesday
  ClassBlock(
    id: 'sample-wed-biology',
    name: 'Biology',
    day: DateTime.wednesday,
    startMinute: 8 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-wed-chemistry',
    name: 'Chemistry',
    day: DateTime.wednesday,
    startMinute: 9 * 60,
    durationMinutes: 60,
  ),
  ClassBlock(
    id: 'sample-wed-math',
    name: 'Mathematics',
    day: DateTime.wednesday,
    startMinute: 10 * 60 + 15,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-wed-history',
    name: 'History',
    day: DateTime.wednesday,
    startMinute: 11 * 60 + 15,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-wed-music',
    name: 'Music',
    day: DateTime.wednesday,
    startMinute: 12 * 60 + 15,
    durationMinutes: 45,
  ),

  // Thursday
  ClassBlock(
    id: 'sample-thu-english',
    name: 'English',
    day: DateTime.thursday,
    startMinute: 8 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-thu-geography',
    name: 'Geography',
    day: DateTime.thursday,
    startMinute: 9 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-thu-physics',
    name: 'Physics',
    day: DateTime.thursday,
    startMinute: 10 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-thu-math',
    name: 'Mathematics',
    day: DateTime.thursday,
    startMinute: 11 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-thu-art',
    name: 'Art',
    day: DateTime.thursday,
    startMinute: 11 * 60 + 55,
    durationMinutes: 90,
  ),

  // Friday
  ClassBlock(
    id: 'sample-fri-chemistry',
    name: 'Chemistry',
    day: DateTime.friday,
    startMinute: 8 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-fri-english',
    name: 'English',
    day: DateTime.friday,
    startMinute: 9 * 60,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-fri-cs',
    name: 'Computer Science',
    day: DateTime.friday,
    startMinute: 10 * 60,
    durationMinutes: 90,
  ),
  ClassBlock(
    id: 'sample-fri-history',
    name: 'History',
    day: DateTime.friday,
    startMinute: 11 * 60 + 40,
    durationMinutes: 50,
  ),
  ClassBlock(
    id: 'sample-fri-pe',
    name: 'Physical Education',
    day: DateTime.friday,
    startMinute: 12 * 60 + 40,
    durationMinutes: 60,
  ),
];
