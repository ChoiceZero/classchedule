import 'dart:io';

import 'package:classchedule/app.dart';
import 'package:classchedule/l10n/l10n.dart';
import 'package:classchedule/models/sample_data.dart';
import 'package:classchedule/store/schedule_store.dart';
import 'package:classchedule/store/settings_store.dart';
import 'package:classchedule/widgets/class_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // The placeholder font of the tests is far wider than a real one.
  setUpAll(() async {
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  for (final language in languageNames.keys) {
    // An overflow is an exception, which fails the test.
    testWidgets('large text fits in $language', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 760);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({
        SettingsStore.languageKey: language,
      });
      final prefs = await SharedPreferences.getInstance();
      final store = ScheduleStore(prefs);
      await store.replaceAll(sampleWeek);
      await tester.pumpWidget(
        ClasscheduleApp(
          store: store,
          settings: SettingsStore(prefs),
          clock: () => DateTime(2026, 12, 24, 10, 55),
        ),
      );
      await tester.pump();

      // On a small phone, "Clear all classes" is below the fold of its sheet.
      await tester.tap(find.byIcon(Icons.more_horiz_rounded));
      await tester.pumpAndSettle();
      final clear = find.byIcon(Icons.delete_sweep_rounded);
      await tester.ensureVisible(clear);
      await tester.pumpAndSettle();
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      Navigator.of(tester.element(find.byType(AlertDialog))).pop();
      await tester.pumpAndSettle();

      final card = find.byType(ClassCard).first;
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(TextField))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.play_circle_rounded));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox());
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('no time is cut in $language at $scale', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(360, 760);
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        SharedPreferences.setMockInitialValues({
          SettingsStore.languageKey: language,
        });
        final prefs = await SharedPreferences.getInstance();
        final store = ScheduleStore(prefs);
        await store.replaceAll(
          sampleWeekIn(lookupAppLocalizations(Locale(language))),
        );
        void expectWholeTimes() {
          for (final element in find.byType(RichText).evaluate()) {
            final text = element.renderObject! as RenderParagraph;
            final content = text.text.toPlainText();
            if (!content.contains(RegExp(r'\d'))) continue;
            expect(text.didExceedMaxLines, isFalse, reason: content);
          }
        }

        for (final now in [
          DateTime(2026, 12, 24, 10, 20), // in class
          DateTime(2026, 12, 23, 17, 47), // 14 h 13 min to go
          DateTime(2026, 12, 26, 9, 10), // next on another day
        ]) {
          await tester.pumpWidget(
            ClasscheduleApp(
              key: ValueKey(now),
              store: store,
              settings: SettingsStore(prefs),
              clock: () => now,
            ),
          );
          await tester.pump();
          expectWholeTimes();
          await tester.tap(find.byIcon(Icons.play_circle_rounded));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expectWholeTimes();
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
