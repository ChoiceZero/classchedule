import 'package:material_ui/material_ui.dart';

/// One pastel family used for class cards and icon tiles.
class SubjectStyle {
  const SubjectStyle({
    required this.soft,
    required this.onSoft,
    required this.strong,
    required this.onStrong,
    required this.icon,
    required this.shape,
  });

  final Color soft;
  final Color onSoft;
  final Color strong;
  final Color onStrong;
  final IconData icon;
  final RoundedPolygon shape;
}

enum _SubjectFamily {
  science('science'),
  language('language'),
  math('math'),
  humanities('humanities'),
  arts('arts'),
  computing('computing'),
  sport('sport'),
  general('general');

  const _SubjectFamily(this.label);
  final String label;
}

const Map<String, _SubjectFamily> _keywords = {
  // Science
  'biology': _SubjectFamily.science,
  'chemistry': _SubjectFamily.science,
  'physics': _SubjectFamily.science,
  'science': _SubjectFamily.science,
  'chem': _SubjectFamily.science,
  'bio': _SubjectFamily.science,
  'anatomy': _SubjectFamily.science,
  'astronomy': _SubjectFamily.science,
  'geology': _SubjectFamily.science,
  // Language
  'english': _SubjectFamily.language,
  'spanish': _SubjectFamily.language,
  'french': _SubjectFamily.language,
  'german': _SubjectFamily.language,
  'latin': _SubjectFamily.language,
  'language': _SubjectFamily.language,
  'literature': _SubjectFamily.language,
  'writing': _SubjectFamily.language,
  'reading': _SubjectFamily.language,
  'grammar': _SubjectFamily.language,
  // Math
  'math': _SubjectFamily.math,
  'mathematics': _SubjectFamily.math,
  'algebra': _SubjectFamily.math,
  'geometry': _SubjectFamily.math,
  'calculus': _SubjectFamily.math,
  'statistics': _SubjectFamily.math,
  // Humanities
  'history': _SubjectFamily.humanities,
  'geography': _SubjectFamily.humanities,
  'government': _SubjectFamily.humanities,
  'civics': _SubjectFamily.humanities,
  'economics': _SubjectFamily.humanities,
  'philosophy': _SubjectFamily.humanities,
  'sociology': _SubjectFamily.humanities,
  // Arts
  'art': _SubjectFamily.arts,
  'music': _SubjectFamily.arts,
  'drama': _SubjectFamily.arts,
  'theatre': _SubjectFamily.arts,
  'theater': _SubjectFamily.arts,
  'dance': _SubjectFamily.arts,
  'design': _SubjectFamily.arts,
  'photography': _SubjectFamily.arts,
  // Computing
  'computer': _SubjectFamily.computing,
  'computing': _SubjectFamily.computing,
  'programming': _SubjectFamily.computing,
  'coding': _SubjectFamily.computing,
  'informatics': _SubjectFamily.computing,
  'technology': _SubjectFamily.computing,
  'robotics': _SubjectFamily.computing,
  // Sport
  'physical': _SubjectFamily.sport,
  'sport': _SubjectFamily.sport,
  'sports': _SubjectFamily.sport,
  'gym': _SubjectFamily.sport,
  'pe': _SubjectFamily.sport,
  'athletics': _SubjectFamily.sport,
  'football': _SubjectFamily.sport,
  'basketball': _SubjectFamily.sport,
  'swimming': _SubjectFamily.sport,
  'yoga': _SubjectFamily.sport,
};

final Map<_SubjectFamily, List<SubjectStyle>> _lightStyles = {
  _SubjectFamily.science: [
    SubjectStyle(
      soft: Color(0xFFD4F3EC),
      onSoft: Color(0xFF064E47),
      strong: Color(0xFF006A61),
      onStrong: Colors.white,
      icon: Icons.biotech_rounded,
      shape: MaterialShapes.cookie9Sided,
    ),
  ],
  _SubjectFamily.language: [
    SubjectStyle(
      soft: Color(0xFFFFE3C7),
      onSoft: Color(0xFF5D3600),
      strong: Color(0xFF9A4F00),
      onStrong: Colors.white,
      icon: Icons.menu_book_rounded,
      shape: MaterialShapes.clover4Leaf,
    ),
  ],
  _SubjectFamily.math: [
    SubjectStyle(
      soft: Color(0xFFD7EAFE),
      onSoft: Color(0xFF163E63),
      strong: Color(0xFF2C6494),
      onStrong: Colors.white,
      icon: Icons.calculate_rounded,
      shape: MaterialShapes.puffyDiamond,
    ),
  ],
  _SubjectFamily.humanities: [
    SubjectStyle(
      soft: Color(0xFFEADDFF),
      onSoft: Color(0xFF3C2868),
      strong: Color(0xFF6547A5),
      onStrong: Colors.white,
      icon: Icons.history_edu_rounded,
      shape: MaterialShapes.flower,
    ),
  ],
  _SubjectFamily.arts: [
    SubjectStyle(
      soft: Color(0xFFFFDDE6),
      onSoft: Color(0xFF621C36),
      strong: Color(0xFFA63D5E),
      onStrong: Colors.white,
      icon: Icons.palette_rounded,
      shape: MaterialShapes.cookie7Sided,
    ),
  ],
  _SubjectFamily.computing: [
    SubjectStyle(
      soft: Color(0xFFE7F2C5),
      onSoft: Color(0xFF334800),
      strong: Color(0xFF4F6B1F),
      onStrong: Colors.white,
      icon: Icons.computer_rounded,
      shape: MaterialShapes.softBurst,
    ),
  ],
  _SubjectFamily.sport: [
    SubjectStyle(
      soft: Color(0xFFD4F3EC),
      onSoft: Color(0xFF064E47),
      strong: Color(0xFF006A61),
      onStrong: Colors.white,
      icon: Icons.sports_basketball_rounded,
      shape: MaterialShapes.cookie9Sided,
    ),
  ],
  _SubjectFamily.general: [
    SubjectStyle(
      soft: Color(0xFFD7EAFE),
      onSoft: Color(0xFF163E63),
      strong: Color(0xFF2C6494),
      onStrong: Colors.white,
      icon: Icons.auto_stories_rounded,
      shape: MaterialShapes.clover4Leaf,
    ),
  ],
};

final Map<_SubjectFamily, List<SubjectStyle>> _darkStyles = {
  _SubjectFamily.science: [
    SubjectStyle(
      soft: Color(0xFF123C38),
      onSoft: Color(0xFFB8F3EB),
      strong: Color(0xFF82D5CA),
      onStrong: Color(0xFF003732),
      icon: Icons.biotech_rounded,
      shape: MaterialShapes.cookie9Sided,
    ),
  ],
  _SubjectFamily.language: [
    SubjectStyle(
      soft: Color(0xFF4A2C08),
      onSoft: Color(0xFFFFDCBE),
      strong: Color(0xFFFFB86A),
      onStrong: Color(0xFF492900),
      icon: Icons.menu_book_rounded,
      shape: MaterialShapes.clover4Leaf,
    ),
  ],
  _SubjectFamily.math: [
    SubjectStyle(
      soft: Color(0xFF163650),
      onSoft: Color(0xFFC3E8FE),
      strong: Color(0xFFA7CCE1),
      onStrong: Color(0xFF0F3444),
      icon: Icons.calculate_rounded,
      shape: MaterialShapes.puffyDiamond,
    ),
  ],
  _SubjectFamily.humanities: [
    SubjectStyle(
      soft: Color(0xFF342452),
      onSoft: Color(0xFFE8DCFF),
      strong: Color(0xFFCBB8F5),
      onStrong: Color(0xFF2F1B52),
      icon: Icons.history_edu_rounded,
      shape: MaterialShapes.flower,
    ),
  ],
  _SubjectFamily.arts: [
    SubjectStyle(
      soft: Color(0xFF4F2033),
      onSoft: Color(0xFFFFD9E2),
      strong: Color(0xFFFFB1C8),
      onStrong: Color(0xFF5E1130),
      icon: Icons.palette_rounded,
      shape: MaterialShapes.cookie7Sided,
    ),
  ],
  _SubjectFamily.computing: [
    SubjectStyle(
      soft: Color(0xFF293B12),
      onSoft: Color(0xFFDDF2B2),
      strong: Color(0xFFBBD47E),
      onStrong: Color(0xFF243300),
      icon: Icons.computer_rounded,
      shape: MaterialShapes.softBurst,
    ),
  ],
  _SubjectFamily.sport: [
    SubjectStyle(
      soft: Color(0xFF123C38),
      onSoft: Color(0xFFB8F3EB),
      strong: Color(0xFF82D5CA),
      onStrong: Color(0xFF003732),
      icon: Icons.sports_basketball_rounded,
      shape: MaterialShapes.cookie9Sided,
    ),
  ],
  _SubjectFamily.general: [
    SubjectStyle(
      soft: Color(0xFF163650),
      onSoft: Color(0xFFC3E8FE),
      strong: Color(0xFFA7CCE1),
      onStrong: Color(0xFF0F3444),
      icon: Icons.auto_stories_rounded,
      shape: MaterialShapes.clover4Leaf,
    ),
  ],
};

_SubjectFamily _familyFor(String name) {
  final lower = name.toLowerCase();
  final words = lower
      .split(RegExp(r'[^a-z]+'))
      .where((word) => word.isNotEmpty);
  for (final word in words) {
    final exact = _keywords[word];
    if (exact != null) return exact;
  }
  for (final entry in _keywords.entries) {
    if (entry.key.length >= 4 && lower.contains(entry.key)) return entry.value;
  }
  return _SubjectFamily.general;
}

final Map<String, SubjectStyle> _lightCache = {};
final Map<String, SubjectStyle> _darkCache = {};

/// Picks a stable pastel palette and icon for [name] in the current brightness.
SubjectStyle styleForSubject(String name, Brightness brightness) {
  final family = _familyFor(name);
  final cache = brightness == Brightness.dark ? _darkCache : _lightCache;
  return cache.putIfAbsent(
    family.label,
    () => (brightness == Brightness.dark ? _darkStyles : _lightStyles)[family]!
        .first,
  );
}

SubjectStyle styleFor(BuildContext context, String name) {
  return styleForSubject(name, Theme.of(context).brightness);
}
