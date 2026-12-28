# Classchedule

A Material 3 Expressive weekly school schedule manager and live class tracker for Android, built with Flutter.

## Features

- **Week** — full Monday–Sunday timetable with a weekly summary (classes, scheduled time, school days), colour-coded class cards, today highlight, and quick add/edit.
- **Now** — a live view that updates every second: the class in progress with its remaining time and progress, or **Rest** with a countdown to the next class, plus **Up next** and a compact list of today's classes.
- Add, edit, and delete classes with a bottom sheet: name, weekday, start time, and duration in 5-minute steps. Overlapping classes and end-of-day conflicts are rejected with inline errors. Deletion supports **Undo**.
- Local persistence with `shared_preferences`. First launch loads a sample week (26 classes); clearing the week keeps it empty. Restore the sample from the week options menu.
- Colors, icons, and organic shapes are chosen automatically from each class name (science, language, math, humanities, arts, computing, sport).
- Light and dark themes follow the system setting; Material 3 Expressive typography, shapes, buttons, floating nav dock, FAB, and wavy progress indicator from `material_ui`.

## Run

```bash
flutter pub get
flutter run
```

## Verify

```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Project layout

- `lib/models/` — class block, live schedule status, sample week
- `lib/store/` — persistent schedule store
- `lib/theme/` — Material 3 Expressive theme and subject palettes
- `lib/widgets/` — wavy progress, class card, nav dock, class editor sheet
- `lib/screens/` — home shell, Week page, Now page
- `test/` — schedule logic, store, formatting, and widget tests
