import 'dart:convert';
import 'dart:io';

import 'package:classchedule/l10n/l10n.dart';
import 'package:classchedule/models/sample_data.dart';
import 'package:classchedule/theme/subject_style.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final placeholder = RegExp(r'\{(\w+)[,}]');
  Set<String> placeholders(Object? message) => {
    for (final match in placeholder.allMatches(message! as String)) match[1]!,
  };

  test('every language has the same messages and placeholders', () {
    final english = arb('en')..removeWhere((key, _) => key.startsWith('@'));
    expect(
      languageNames.keys,
      unorderedEquals([
        for (final locale in AppLocalizations.supportedLocales)
          locale.languageCode,
      ]),
    );
    for (final language in languageNames.keys) {
      final messages = arb(language)
        ..removeWhere((key, _) => key.startsWith('@'));
      expect(messages.keys.toSet(), english.keys.toSet(), reason: language);
      for (final key in english.keys) {
        // Each language picks the parts that suit its order of day and month.
        if (key == 'weekRangeSameMonth') continue;
        expect(
          placeholders(messages[key]),
          placeholders(english[key]),
          reason: '$language $key',
        );
      }
    }
  });

  test('tutorials have the same number of steps in every language', () {
    final english = arb('en');
    for (final language in languageNames.keys) {
      final messages = arb(language);
      for (final key in english.keys.where((key) => key.endsWith('Steps'))) {
        if (key.startsWith('@')) continue;
        expect(
          '\n'.allMatches(messages[key] as String).length,
          '\n'.allMatches(english[key] as String).length,
          reason: '$language $key',
        );
      }
    }
  });

  test('the privacy text is complete in every language', () {
    List<bool> parts(String text) => [
      for (final part in text.split('\n\n')) part.startsWith('## '),
    ];
    final english = File('PRIVACY.md').readAsStringSync();
    for (final language in languageNames.keys) {
      final l10n = lookupAppLocalizations(Locale(language));
      final text = File(l10n.privacyFile).readAsStringSync();
      expect(parts(text), parts(english), reason: language);
      // It names these rows of the app.
      for (final row in [l10n.cloudBackup, l10n.reportBug, l10n.erase]) {
        expect(text, contains(row), reason: language);
      }
    }
  });

  test('the sample week has the same colors in every language', () {
    for (final language in languageNames.keys) {
      final week = sampleWeekIn(lookupAppLocalizations(Locale(language)));
      for (var i = 0; i < week.length; i++) {
        expect(
          styleForSubject(week[i].name, Brightness.light).icon,
          styleForSubject(sampleWeek[i].name, Brightness.light).icon,
          reason: '$language ${week[i].name}',
        );
      }
    }
  });

  test('"Physical" alone does not make a class sport', () {
    IconData icon(String name) => styleForSubject(name, Brightness.light).icon;
    expect(icon('Physical Science'), icon('Science'));
    expect(icon('Physical Geography'), icon('Geography'));
    expect(icon('Physical Training'), icon('Sport'));
  });
}
