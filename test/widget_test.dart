import 'dart:async';
import 'dart:convert';

import 'package:classchedule/app.dart';
import 'package:classchedule/app_info.dart';
import 'package:classchedule/models/class_block.dart';
import 'package:classchedule/models/sample_data.dart';
import 'package:classchedule/store/schedule_store.dart';
import 'package:classchedule/store/settings_store.dart';
import 'package:classchedule/theme/app_theme.dart';
import 'package:classchedule/util/device.dart';
import 'package:classchedule/widgets/class_card.dart';
import 'package:classchedule/widgets/wavy_progress.dart';
import 'package:classchedule/screens/error_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ScheduleStore> makeStore({String? raw}) async {
  SharedPreferences.setMockInitialValues(
    raw == null ? {} : {ScheduleStore.storageKey: raw},
  );
  final prefs = await SharedPreferences.getInstance();
  final store = ScheduleStore(prefs);
  await store.load();
  if (raw == null) await store.replaceAll(sampleWeek);
  return store;
}

/// Preferences whose writes fail while [failing] is set.
class FlakyPrefs implements SharedPreferences {
  final Map<String, String> saved = {};
  bool failing = false;

  /// While set too, a write throws, as it does when the platform fails.
  bool throwing = false;

  bool get _failed {
    if (failing && throwing) throw PlatformException(code: 'storage');
    return failing;
  }

  /// While set, writes wait for it.
  Completer<void>? gate;

  @override
  String? getString(String key) => saved[key];

  @override
  Future<bool> setString(String key, String value) async {
    await gate?.future;
    if (_failed) return false;
    saved[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    if (_failed) return false;
    saved.remove(key);
    return true;
  }

  @override
  Future<bool> clear() async {
    if (_failed) return false;
    saved.clear();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Opens the settings and the row called [title] in them.
Future<void> openFromSettings(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
  final row = find.text(title, skipOffstage: false);
  await tester.scrollUntilVisible(row, 200);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

String encoded(List<ClassBlock> blocks) =>
    jsonEncode([for (final block in blocks) block.toJson()]);

void main() {
  testWidgets('week overview shows sample classes and live Now tab', (
    tester,
  ) async {
    final store = await makeStore();
    // Thursday, Dec 24 2026, 10:20 — Physics 10:00–10:50 is in progress.
    DateTime clock() => DateTime(2026, 12, 24, 10, 20);

    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: clock,
      ),
    );
    await tester.pump();

    expect(find.text('Week overview'), findsOneWidget);
    expect(find.text('Dec 21 – 27'), findsOneWidget);
    expect(find.text('THIS WEEK'), findsOneWidget);
    expect(find.text('26 classes'), findsOneWidget);
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.text('Physics'), findsWidgets);
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_circle_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Right now'), findsOneWidget);
    expect(find.text('IN CLASS'), findsOneWidget);
    expect(find.text('30 min'), findsOneWidget);
    expect(find.text('left'), findsOneWidget);
    expect(find.text('Ends at 10:50 AM'), findsOneWidget);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Mathematics'), findsWidgets);
    expect(find.text('in 40 min'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Now tab shows Rest and countdown between classes', (
    tester,
  ) async {
    final store = await makeStore();
    // 10:55 — Physics ended at 10:50, Mathematics starts at 11:00.
    DateTime clock() => DateTime(2026, 12, 24, 10, 55);

    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: clock,
      ),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.play_circle_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('FREE TIME'), findsOneWidget);
    expect(find.text('Rest'), findsOneWidget);
    expect(find.text('5 min'), findsOneWidget);
    expect(find.text('to go'), findsOneWidget);
    expect(find.text('Take a break before Mathematics.'), findsOneWidget);
    expect(find.text('Next: Mathematics · Today, 11:00 AM'), findsOneWidget);
    expect(find.text('in 5 min'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('empty week validates name and adds first class', (tester) async {
    final store = await makeStore(raw: '[]');
    DateTime clock() => DateTime(2026, 12, 24, 10, 20);

    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: clock,
      ),
    );
    await tester.pump();

    expect(find.text('Your week is wide open'), findsOneWidget);
    expect(find.text('26 classes'), findsNothing);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add class'));
    await tester.pumpAndSettle();
    expect(find.text('Add class'), findsWidgets);

    final save = find.widgetWithText(FilledButton, 'Add class');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();
    expect(find.text('Give this class a name.'), findsOneWidget);
    expect(store.classes, isEmpty);

    await tester.enterText(find.byType(TextField), 'Calculus');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(store.classes.length, 1);
    expect(store.classes.single.name, 'Calculus');
    // Thursday is preselected because the fixed clock is a school day.
    expect(store.classes.single.day, DateTime.thursday);
    expect(find.text('Calculus'), findsOneWidget);
    expect(find.text('1 class'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('editing into an overlapping slot shows inline conflict error', (
    tester,
  ) async {
    final store = await makeStore();
    DateTime clock() => DateTime(2026, 12, 24, 10, 20);

    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: clock,
      ),
    );
    await tester.pump();

    // First card is Monday Mathematics 08:00–08:50.
    await tester.tap(find.byType(ClassCard).first);
    await tester.pumpAndSettle();
    expect(find.text('Edit class'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tue'));
    await tester.pump();

    final save = find.widgetWithText(FilledButton, 'Save changes');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pump();

    expect(
      find.textContaining('Overlaps Physics at 8:15 AM – 9:05 AM'),
      findsOneWidget,
    );
    expect(store.classes.length, sampleWeek.length);
    final math = store.byId('sample-mon-math')!;
    expect(math.day, DateTime.monday);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('week overview moves on by itself', (tester) async {
    final store = await makeStore();
    var now = DateTime(2026, 12, 24, 23, 59, 30);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => now,
      ),
    );
    await tester.pump();
    Finder today(String date) => find.descendant(
      of: find.ancestor(of: find.text('Today'), matching: find.byType(Row)),
      matching: find.text(date),
    );
    expect(today('Dec 24'), findsOneWidget);

    now = DateTime(2026, 12, 25);
    await tester.pump(const Duration(seconds: 30));
    expect(today('Dec 25'), findsOneWidget);

    // A phone that slept for days refreshes as soon as the app is back.
    now = DateTime(2026, 12, 28, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Dec 28 – Jan 3'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tabs switch with animations turned off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = await makeStore();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.tap(find.byIcon(Icons.play_circle_rounded));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Right now'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('screen readers can open a class', (tester) async {
    final handle = tester.ensureSemantics();
    final store = await makeStore();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    tester.semantics.tap(find.semantics.byLabel(RegExp('Mathematics')).first);
    await tester.pumpAndSettle();
    expect(find.text('Edit class'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    handle.dispose();
  });

  testWidgets('a failed save keeps the timetable and says so', (tester) async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    prefs.failing = true;

    await tester.tap(find.byType(ClassCard).first);
    await tester.pumpAndSettle();
    final delete = find.byTooltip('Delete class');
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Could not delete the class. Try again.'), findsOneWidget);
    expect(store.classes.length, sampleWeek.length);

    // A failed Undo can be tried again.
    prefs.failing = false;
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(store.classes.length, sampleWeek.length - 1);
    prefs.failing = true;
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.classes.length, sampleWeek.length - 1);
    prefs.failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(store.classes.length, sampleWeek.length);

    await tester.pumpWidget(const SizedBox());
  });

  test('every change reports a write that throws', () async {
    final prefs = FlakyPrefs()..saved[ScheduleStore.storageKey] = 'damaged';
    final store = ScheduleStore(prefs);
    await store.load();
    prefs
      ..failing = true
      ..throwing = true;
    for (final change in [
      () => store.replaceAll(sampleWeek),
      store.discardDamaged,
      store.eraseAll,
      () => SettingsStore(prefs).setCloudBackup(false),
    ]) {
      await expectLater(change(), throwsA(isA<ScheduleSaveException>()));
    }
    expect(store.damaged, 'damaged');
  });

  test('a change made during one that fails keeps the saved classes', () async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    final art = ClassBlock(
      id: 'art',
      name: 'Art',
      day: DateTime.sunday,
      startMinute: 600,
      durationMinutes: 50,
    );
    prefs.failing = true;
    final both = [store.replaceAll(const []), store.saveClass(art)];
    for (final change in both) {
      await expectLater(change, throwsA(isA<ScheduleSaveException>()));
    }
    expect(store.classes.length, sampleWeek.length);

    prefs.failing = false;
    await store.saveClass(art);
    expect(store.classes.length, sampleWeek.length + 1);

    // A clear that fails keeps its classes, so their slots stay taken.
    final taken = store.classes.first;
    final late = taken.toJson()..['id'] = 'late';
    prefs.failing = true;
    final clearing = store.replaceAll(const []);
    final failed = expectLater(clearing, throwsA(isA<ScheduleSaveException>()));
    final saving = store.saveClass(ClassBlock.tryParse(late)!);
    await failed;
    prefs.failing = false;
    expect((await saving)?.id, taken.id);
    expect(store.classes.length, sampleWeek.length + 1);
  });

  test('an Undo queued behind a clear stays out of the cleared week', () async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    final removed = store.classes.first;
    await store.removeClass(removed);

    prefs.gate = Completer();
    final clearing = store.replaceAll(const []);
    final restoring = expectLater(
      store.restoreClass(removed),
      throwsA(isA<TimetableChangedException>()),
    );
    await Future<void>.delayed(Duration.zero);
    // Nothing shows as cleared until it is saved.
    expect(store.classes.length, sampleWeek.length - 1);
    prefs.gate!.complete();

    await clearing;
    await restoring;
    expect(store.classes, isEmpty);
    // Nor does an Undo tapped later.
    await expectLater(
      store.restoreClass(removed),
      throwsA(isA<TimetableChangedException>()),
    );
  });

  test('an editor from a replaced week changes nothing', () async {
    final store = await makeStore();
    final stock = store.classes.first;
    final mine = stock.copyWith(name: 'Mine');
    await store.saveClass(mine, edited: stock);
    await store.replaceAll(sampleWeek);
    final stale = throwsA(isA<TimetableChangedException>());
    await expectLater(store.saveClass(mine, edited: mine), stale);
    await expectLater(store.removeClass(mine), stale);
    expect(store.classes, sampleWeek);

    await store.replaceAll(const []);
    await expectLater(store.saveClass(stock, edited: stock), stale);
    expect(store.classes, isEmpty);
  });

  testWidgets('loading the sample asks about a class still being saved', (
    tester,
  ) async {
    final prefs = FlakyPrefs()..saved[ScheduleStore.storageKey] = '[]';
    final store = ScheduleStore(prefs);
    await store.load();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    prefs.gate = Completer();
    final saving = store.saveClass(sampleWeek.first);
    final load = find.text('Load sample week');
    await tester.ensureVisible(load);
    await tester.tap(load);
    await tester.tap(load);
    prefs.gate!.complete();
    await saving;
    await tester.pumpAndSettle();

    expect(find.text('Load sample week?'), findsOneWidget);
    expect(store.classes, [sampleWeek.first]);
    await tester.tap(find.text('Load sample'));
    await tester.pumpAndSettle();
    expect(store.classes, sampleWeek);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a save that fails while the editor closes is reported', (
    tester,
  ) async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(ClassCard).first);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save changes');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    prefs
      ..failing = true
      ..gate = Completer();
    await tester.tap(save);
    Navigator.of(tester.element(find.text('Edit class'))).pop();
    await tester.pump();
    prefs.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Could not save the class. Try again.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('closing the editor while it deletes still offers Undo', (
    tester,
  ) async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(ClassCard).first);
    await tester.pumpAndSettle();
    final delete = find.byTooltip('Delete class');
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    prefs.gate = Completer();
    await tester.tap(delete);
    Navigator.of(tester.element(find.text('Edit class'))).pop();
    // Finish while the sheet is still sliding out.
    await tester.pump();
    prefs.gate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Week overview'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a clear that fails keeps the Undo', (tester) async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(ClassCard).first);
    await tester.pumpAndSettle();
    final delete = find.byTooltip('Delete class');
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();

    prefs.failing = true;
    await tester.tap(find.byTooltip('Week options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('Could not clear the week. Try again.'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    prefs.failing = false;
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.classes.length, sampleWeek.length);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('clearing asks again about a class saved meanwhile', (
    tester,
  ) async {
    final prefs = FlakyPrefs()
      ..saved[ScheduleStore.storageKey] = encoded([sampleWeek.first]);
    final store = ScheduleStore(prefs);
    await store.load();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    prefs.gate = Completer();
    final saving = store.saveClass(sampleWeek.last);
    await tester.tap(find.byTooltip('Week options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all classes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('all 1 class from'), findsOneWidget);
    await tester.tap(find.text('Clear all'));
    prefs.gate!.complete();
    await saving;
    await tester.pumpAndSettle();
    expect(find.textContaining('all 2 classes from'), findsOneWidget);
    expect(store.classes.length, 2);
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(store.classes, isEmpty);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the editor takes no changes while it saves', (tester) async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(ClassCard).first);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save changes');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    prefs.gate = Completer();
    await tester.tap(save);
    await tester.pump();

    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.onSelected, isNull);
    }
    for (final button in [
      find.widgetWithIcon(IconButton, Icons.remove_rounded),
      find.widgetWithIcon(IconButton, Icons.add_rounded),
    ]) {
      expect(tester.widget<IconButton>(button).onPressed, isNull);
    }
    final time = find.ancestor(
      of: find.byIcon(Icons.schedule_rounded),
      matching: find.bySubtype<OutlinedButton>(),
    );
    expect(tester.widget<OutlinedButton>(time).onPressed, isNull);

    prefs.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Edit class'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the language can be changed and is kept', (tester) async {
    final prefs = FlakyPrefs();
    final store = await makeStore();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(prefs),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.translate_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    expect(SettingsStore(prefs).language, 'es');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('21 – 27 dic'), findsOneWidget);
    expect(find.text('26 clases'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a phone in another language gets English', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('it', 'IT')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 10, 20),
      ),
    );
    await tester.pump();
    expect(find.text('Week overview'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the progress wave stays inside its box', (tester) async {
    await tester.pumpWidget(
      const Center(
        child: SizedBox(
          width: 276,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: WavyProgress(
              progress: 0.4,
              color: Colors.black,
              trackColor: Colors.grey,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final ends = <double>[];
    expect(
      find.descendant(
        of: find.byType(WavyProgress),
        matching: find.byType(CustomPaint),
      ),
      paints..everything((method, arguments) {
        if (method == #drawPath) {
          ends.add((arguments.first as Path).getBounds().right);
        }
        return true;
      }),
    );
    expect(ends, [276, closeTo(276 * 0.4, 0.01)]);
  });

  testWidgets('theme and colors can be changed and are kept', (tester) async {
    final prefs = FlakyPrefs();
    const device = DeviceInfo(accent: Color(0xFF6750A4));
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: SettingsStore(prefs, device: device),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    ThemeData theme() => Theme.of(tester.element(find.text('Settings')));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final teal = theme().colorScheme.primary;
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(theme().brightness, Brightness.dark);
    await tester.tap(find.text('Light'));
    await tester.tap(find.text('Wallpaper'));
    await tester.pumpAndSettle();
    expect(theme().colorScheme.primary, isNot(teal));

    // A restored backup can ask for a wallpaper color the phone does not have.
    final kept = SettingsStore(prefs, device: device);
    expect(kept.themeMode, ThemeMode.light);
    expect(kept.palette, AppPalette.wallpaper);
    expect(SettingsStore(prefs).palette, AppPalette.teal);

    // Without storage the change shows, with a warning.
    prefs.failing = true;
    await tester.tap(find.text('Rose'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save this setting'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  test('text is readable in every palette', () {
    double contrast(Color a, Color b) {
      final light = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (light[1] + 0.05) / (light[0] + 0.05);
    }

    for (final palette in AppPalette.values) {
      for (final brightness in Brightness.values) {
        final colors = buildAppTheme(
          brightness,
          seed: palette.seed ?? const Color(0xFFFFFF00),
        ).colorScheme;
        for (final (background, text) in [
          (colors.surface, colors.onSurface),
          (colors.surfaceContainerHigh, colors.onSurfaceVariant),
          (colors.surfaceContainerLow, colors.primary),
          (colors.primary, colors.onPrimary),
          (colors.primaryContainer, colors.onPrimaryContainer),
          (colors.secondaryContainer, colors.onSecondaryContainer),
        ]) {
          expect(
            contrast(background, text),
            greaterThanOrEqualTo(4.5),
            reason: '$palette $brightness',
          );
        }
      }
    }
  });

  testWidgets('About shows the version and opens the links', (tester) async {
    final opened = <Object?>[];
    var hasBrowser = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('classchedule/device'),
      (call) async {
        opened.add(call.arguments);
        return hasBrowser;
      },
    );
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: SettingsStore(
          FlakyPrefs(),
          device: const DeviceInfo(version: '1.2.3'),
        ),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await openFromSettings(tester, 'About');
    expect(find.text('Version 1.2.3'), findsOneWidget);
    await tester.tap(find.text('Source code'));
    await tester.pumpAndSettle();
    expect(opened, [repositoryUrl]);

    hasBrowser = false;
    await tester.tap(find.text('Developer'));
    await tester.pumpAndSettle();
    expect(find.text('Could not open $developerUrl'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Help opens an answer', (tester) async {
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await openFromSettings(tester, 'Help');
    await tester.tap(find.text('I deleted a class by mistake'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tap “Undo”'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Tutorials list their steps', (tester) async {
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: SettingsStore(FlakyPrefs()),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await openFromSettings(tester, 'Tutorials');
    expect(find.text('Create your first class'), findsOneWidget);
    expect(find.text('Tap “Add class”.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Cloud backup can be turned off', (tester) async {
    final prefs = FlakyPrefs();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: SettingsStore(prefs),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await openFromSettings(tester, 'Cloud backup');
    // The exact key and value that BackupAgent.kt reads.
    expect(prefs.getString('classchedule.cloudBackup'), 'off');
    expect(find.textContaining('stays out of the cloud'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Export, delete all data, import', (tester) async {
    String? file;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('classchedule/device'),
      (call) async {
        if (call.method == 'openFile') return file;
        file = (call.arguments as Map)['text'] as String;
        return true;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('classchedule/device'),
        null,
      ),
    );
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.replaceAll(sampleWeek);
    final settings = SettingsStore(prefs);
    await settings.setPalette(AppPalette.rose);
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: settings,
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();

    await openFromSettings(tester, 'Delete all data');
    await tester.tap(find.widgetWithText(TextButton, 'Export timetable'));
    await tester.pumpAndSettle();
    expect(file, isNotNull);
    prefs.failing = true;
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not delete'), findsOneWidget);
    expect(store.classes, sampleWeek);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    prefs.failing = false;
    await tester.tap(find.text('Delete all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(prefs.saved, isEmpty);
    expect(store.classes, isEmpty);
    expect(settings.palette, AppPalette.teal);

    // Back at the setup, where an import is a first week too.
    expect(find.text('Welcome to Classchedule'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Import timetable'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Import timetable'));
    await tester.pumpAndSettle();
    expect(store.classes, sampleWeek);
    expect(find.text('Week overview'), findsOneWidget);
    await openFromSettings(tester, 'Import timetable');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Every class is already there.
    await tester.tap(find.text('Import timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(store.classes, sampleWeek);
    expect(find.textContaining('Skipped'), findsOneWidget);

    await store.removeClass(sampleWeek.first);
    await tester.tap(find.text('Import timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(store.classes, hasLength(sampleWeek.length));

    file = 'not a timetable';
    await tester.tap(find.text('Import timetable'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not a Classchedule file'), findsOneWidget);
    expect(store.classes, hasLength(sampleWeek.length));

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('The first start asks how to begin', (tester) async {
    final prefs = FlakyPrefs();
    final store = ScheduleStore(prefs);
    await store.load();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(prefs),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Empty week'));
    prefs.failing = true;
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    prefs.failing = false;
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Your week is wide open'), findsOneWidget);

    // Not asked again.
    final reloaded = ScheduleStore(prefs);
    await reloaded.load();
    expect(reloaded.isNew, isFalse);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A damaged timetable is kept until it is discarded', (
    tester,
  ) async {
    final raw = jsonEncode([
      sampleWeek.first.toJson(),
      {...sampleWeek.last.toJson(), 'day': 9},
    ]);
    final prefs = FlakyPrefs()..saved[ScheduleStore.storageKey] = raw;
    final store = ScheduleStore(prefs);
    await store.load();
    await tester.pumpWidget(
      ClasscheduleApp(
        store: store,
        settings: SettingsStore(prefs),
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    expect(find.text('Some classes could not be read'), findsOneWidget);
    expect(store.classes, [sampleWeek.first]);

    // A change overwrites the timetable, but the copy outlives it.
    await store.replaceAll(const []);
    final reloaded = ScheduleStore(prefs);
    await reloaded.load();
    expect(reloaded.damaged, raw);

    await tester.pump();
    await tester.tap(find.text('Discard original'));
    await tester.pumpAndSettle();
    expect(find.text('Some classes could not be read'), findsNothing);
    expect(prefs.saved.keys, [ScheduleStore.storageKey]);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('The error page works without the app around it', (tester) async {
    // The first one the app has, as everywhere else in the app.
    tester.platformDispatcher.localesTestValue = const [
      Locale('eu', 'ES'),
      Locale('de', 'DE'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    var retries = 0;
    await tester.pumpWidget(ErrorPage(onRetry: () => retries++));
    await tester.tap(find.text('Noch einmal versuchen'));
    expect(retries, 1);

    // In place of one row of a list.
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(children: const [ErrorPage(language: 'en')]),
      ),
    );
    expect(find.text('Something went wrong here'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('Privacy shows the text of the app language', (tester) async {
    final settings = SettingsStore(FlakyPrefs());
    await tester.pumpWidget(
      ClasscheduleApp(
        store: await makeStore(),
        settings: settings,
        clock: () => DateTime(2026, 12, 24, 16, 20),
      ),
    );
    await tester.pump();
    await openFromSettings(tester, 'Privacy');
    expect(find.text('What is stored'), findsOneWidget);
    await settings.setLanguage('fr');
    await tester.pumpAndSettle();
    expect(find.text('Ce qui est enregistré'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
