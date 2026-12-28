<img src="assets/icon.png" width="96" alt="">

# Classchedule

[![CI](https://github.com/ChoiceZero/classchedule/actions/workflows/ci.yml/badge.svg)](https://github.com/ChoiceZero/classchedule/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-0D9488.svg)](LICENSE)

A Material 3 Expressive weekly school schedule manager and live class tracker for Android, built with Flutter.

![The Week tab, the Now tab in light and in dark German, and the settings in Spanish](docs/screenshots.png)

## Install

Download the `.apk` file from the [newest release](https://github.com/ChoiceZero/classchedule/releases) and open it on a phone with Android 7.0 or later. Android asks once whether your browser may install apps. The `.aab` file is for app stores.

## Features

- **Week** — full Monday–Sunday timetable with a weekly summary (classes, scheduled time, school days), colour-coded class cards, today highlight, and quick add/edit.
- **Now** — a live view that updates every second: the class in progress with its remaining time and progress, or **Rest** with a countdown to the next class, plus **Up next** and a compact list of today's classes.
- Add, edit, and delete classes with a bottom sheet: name, weekday, start time, and duration in 5-minute steps. Overlapping classes and end-of-day conflicts are rejected with inline errors. Deletion supports **Undo**.
- Local persistence with `shared_preferences`. The setup on the first launch starts with a sample week (26 classes) or an empty one. Restore the sample from the week options menu.
- Colors, icons, and organic shapes are chosen automatically from each class name (science, language, math, humanities, arts, computing, sport).
- System, light and dark theme, six color palettes, and your wallpaper colors from Android 12 on. Material 3 Expressive typography, shapes, buttons, floating nav dock, FAB, and wavy progress indicator from `material_ui`.
- English, Spanish, French, German and Portuguese, with help and tutorials in the app.
- Export and import of the timetable as a JSON file, and a switch for the cloud backup.
- No account, no ads, no tracking, and no internet permission. See [PRIVACY.md](PRIVACY.md).

## Use

1. Choose the sample week or an empty week on the first launch.
2. Tap **Add class** for each class. A subject on three days needs three classes.
3. Open **Now** to see how long the current class lasts and what comes next.

The gear opens the settings, with the help, the tutorials and your data.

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
- `lib/store/` — persistent schedule and settings
- `lib/l10n/` — the texts of the app, one `.arb` file per language
- `lib/util/` — formatting, timetable files, bug reports, and the channel to `MainActivity.kt`
- `lib/theme/` — Material 3 Expressive theme and subject palettes
- `lib/widgets/` — wavy progress, class card, nav dock, class editor sheet, settings rows
- `lib/screens/` — home shell, Week page, Now page, setup, settings and the pages behind them
- `test/` — schedule logic, store, formatting, translation, and widget tests
- `.github/` — CI and the release workflows

## Translate

Each language is one file in `lib/l10n/` and one privacy text in `assets/privacy/`. For a new language, copy `app_en.arb` without the `@` entries, translate it, point `privacyFile` to the new privacy text, and add the language to `lib/l10n/l10n.dart`. `flutter test` finds missing texts.

## Release

Start **Prerelease** (`1.0.0-beta.1`) or **Release** (`1.0.0`) under *Actions* on GitHub. Both run the CI, build the APK and the AAB, sign them, and publish them with the merged pull requests as notes. The version comes from the git tags.

They stop without a signing key. Create it once:

```bash
keytool -genkeypair -keystore ~/classchedule-release.jks -alias classchedule -keyalg RSA -keysize 4096 -validity 10000
base64 -w0 ~/classchedule-release.jks | gh secret set ANDROID_KEYSTORE
gh secret set ANDROID_KEYSTORE_PASSWORD
gh secret set ANDROID_KEY_ALIAS --body classchedule
gh secret set ANDROID_KEY_PASSWORD
```

`keytool` asks for one password, which is the answer to both password prompts. Keep the file and the password in two safe places, never in this repository. Android refuses updates signed with another key, so a lost key ends the updates for everyone who installed the APK.

## Support

[GitHub Sponsors](https://github.com/sponsors/ChoiceZero) · [Buy Me a Coffee](https://buymeacoffee.com/ChoiceZero)

## License

[MIT](LICENSE) © 2026 Unax Martinez Llorente ([ChoiceZero](https://github.com/ChoiceZero))

Made with ❤️ in the Basque Country, Spain
