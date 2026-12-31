import 'dart:io';

import 'package:classchedule/app.dart';
import 'package:classchedule/l10n/l10n.dart';
import 'package:classchedule/models/sample_data.dart';
import 'package:classchedule/store/schedule_store.dart';
import 'package:classchedule/store/settings_store.dart';
import 'package:classchedule/widgets/class_card.dart';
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
  }
}
