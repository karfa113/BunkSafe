<div align="center">

<img src="assets/icon.png" alt="BunkSafe logo" width="112" />

# BunkSafe

**Know exactly when you can skip - and when you can't.**

A student attendance tracker built with Flutter. Set up your weekly routine
once, mark each class in one tap, and let the app tell you how many classes you
can safely bunk before your percentage dips below your target.

[![Flutter](https://img.shields.io/badge/Flutter-3.44+-1e4a37?logo=flutter&logoColor=f5ecd7)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11+-17382a?logo=dart&logoColor=f5ecd7)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-b6f522?labelColor=0b1f16)](LICENSE)
[![Version](https://img.shields.io/badge/version-2.1.0-ea5328?labelColor=0b1f16)](pubspec.yaml)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-fad524?labelColor=0b1f16)](https://github.com/karfa113/BunkSafe/pulls)

</div>

---

## Contents

- [What is BunkSafe?](#what-is-bunksafe)
- [Features](#features)
- [How attendance is calculated](#how-attendance-is-calculated)
- [Download & install](#download--install)
- [Build from source](#build-from-source)
- [Project structure](#project-structure)
- [Tech stack](#tech-stack)
- [Platforms](#platforms)
- [Privacy](#privacy)
- [Contributing](#contributing)
- [Product page](#product-page)
- [Roadmap ideas](#roadmap-ideas)
- [License & branding](#license--branding)

## What is BunkSafe?

BunkSafe is a **free, offline, open-source** attendance tracker for students.
It is built around one question: *can I skip the next class?*

You define your weekly timetable and target percentage once. Every day the app
shows the classes you have, lets you mark them Present / Absent / Off in one
tap, and continuously computes how many more you can miss without falling below
your target - or how many you must attend in a row to climb back.

Version **2.1.0** keeps the complete visual redesign in a flat "sticker book"
style: forest-green paper, cream ink, chunky outlined stickers and three flat
accent colors (orange, yellow, lime). The UI is compact, playful and built to
be read at a glance, with a guided tour on first launch.

## Features

### Attendance tracking
- **One-tap marking** - Present / Absent / Off for every class
- **Swipe to mark** on the Today screen (right = Present, left = Absent)
- **Bulk marking** - mark every class of a day at once, or select any set of
  dates on the calendar (not just a range) and apply a status to all of them
- **Extra / make-up classes** - add one-off sessions outside the weekly routine
- **Attended-so-far baseline** - when adding a subject mid-semester, enter
  Classes held / Present / Absent and stats pick up where you left off
- **Holiday-aware** - date ranges registered as holidays are skipped from
  stats instead of counting as unmarked
- **CSV export / import** - share your marks as a spreadsheet-ready CSV from
  Settings, then paste it back or simply open the file with BunkSafe to restore
  it on any device

### Routine
- **Weekly routine** - place subjects on each weekday; today's list is
  generated automatically
- **Drag to reorder** - long-press a class and move it within its day, like
  rearranging apps on a phone home screen
- **Day quick-add** - the `+` on any day row adds classes to that day only, so
  you never pick the weekday twice
- **Routine PDF export** - a tabular PDF with teacher names, ready to share

### Insights
- **Live overall and per-subject percentages**
- **Safe-to-bunk count** - how many classes you can miss and stay at target
- **Catch-up count** - how many classes in a row you need to attend to recover
- **Per-subject targets** - override the global target (e.g. 60% for a lab,
  75% for theory)
- **Extra-curricular (ECA) credits** - add attended classes without adding held
  ones
- **Attendance report PDF** - overall summary plus a per-subject breakdown

### Comfort
- **Sticker-book design system** - compact type, flat colors, hard shadows,
  press-sink buttons, reduced-motion support, 48px tap targets
- **Dark, warm palette** - forest green with cream ink, no pure black or white
- **Local reminders** - timezone-aware class notifications
- **Android home-screen widget** - today's classes and safe-to-bunk count
- **First-run tour** - a short, skippable walkthrough; replay it from Settings
- **Fully offline** - no account, no server, no analytics

## How attendance is calculated

Only classes that actually happened count against you:

```
held      = present + absent
attended  = present (+ ECA credits)
percent   = attended / held × 100      (0 when held = 0)
```

- **Off** days are excused: they are not held and not missed.
- **Holidays** are skipped entirely.
- **Safe to skip** is the largest `n` such that
  `attended / (held + n) ≥ target`.
- Below target, the app shows how many consecutive attends are needed to reach
  it: the smallest `n` such that `(attended + n) / (held + n) ≥ target`.

## Download & install

Grab the latest APK from
[GitHub Releases](https://github.com/karfa113/BunkSafe/releases/latest):

1. Download `app-release.apk`.
2. Allow "install from unknown sources" for your browser/file manager.
3. Open the APK and install.

There is no Play Store listing yet. iOS, web and desktop builds are possible
from source (see below).

> **Note:** release builds currently use the debug signing config. Configure a
> release keystore in `android/app/build.gradle.kts` before publishing anywhere
> that verifies signatures.

## Build from source

**Requirements:** Flutter 3.44+ (Dart ^3.11.4), Android Studio or Xcode
depending on your target platform.

```bash
git clone https://github.com/karfa113/BunkSafe.git
cd BunkSafe
flutter pub get
flutter run
```

Useful commands:

```bash
flutter analyze          # static analysis - should be clean
flutter test             # widget + logic test suite
flutter build apk --release
flutter build apk --split-per-abi   # smaller per-architecture APKs
```

Run on a specific platform:

```bash
flutter run -d android
flutter run -d ios
flutter run -d chrome
flutter run -d windows
```

## Project structure

```
BunkSafe/
├── lib/
│   ├── main.dart                  # entry point + boot splash hand-off
│   ├── app_state.dart             # Provider state, attendance math, settings
│   ├── models.dart                # ClassItem, Subject, ExtraClass, Holiday, AttendanceStatus
│   ├── storage.dart               # SharedPreferences persistence
│   ├── theme.dart                 # sticker-book palette, typography, ThemeData
│   ├── screens/
│   │   ├── home_screen.dart       # tab shell + floating glass tab bar
│   │   ├── splash_screen.dart     # logo + buffering bar while booting
│   │   ├── today_screen.dart      # day list, swipe/bulk marking, extras
│   │   ├── routine_screen.dart    # weekly rows, drag reorder, class editor
│   │   ├── calendar_screen.dart   # month grid, multi-select bulk marking
│   │   ├── stats_screen.dart      # overall + per-subject attendance
│   │   └── settings_screen.dart   # target, ECA, data actions, about
│   ├── services/
│   │   ├── csv_io.dart
│   │   ├── notification_service.dart
│   │   ├── routine_pdf.dart
│   │   └── widget_sync.dart
│   └── widgets/
│       ├── sticker.dart          # design-system primitives
│       ├── attendance_summary.dart
│       ├── class_card.dart
│       ├── logo.dart
│       ├── add_subject_sheet.dart
│       └── add_extra_class_sheet.dart
├── test/                         # widget, edge-case and icon-generation tests
├── docs/                         # static product page (GitHub Pages)
├── assets/                       # icon + Anton/Outfit fonts
├── android/  ios/  web/  linux/  macos/  windows/
└── pubspec.yaml
```

## Tech stack

- **Flutter** & **Dart**
- **provider** - state management (`AppState` is a `ChangeNotifier`)
- **shared_preferences** - local persistence (routine, subjects, marks, settings)
- **flutter_local_notifications** + **timezone** + **flutter_timezone** -
  scheduled reminders
- **pdf** + **printing** + **share_plus** + **path_provider** - PDF generation
  and sharing
- **home_widget** - Android home-screen widget sync
- **intl** - date formatting

## Platforms

The codebase targets every Flutter platform, with **Android as the primary
product** (APK distribution, widget and notifications). iOS, web, Windows,
macOS and Linux build from the same source.

## Privacy

- No account, no server, no analytics, no ads, no tracking SDKs.
- Attendance data is stored on your device and never uploaded.
- The optional **APK updates** signup is the only network request: when it is
  connected, it sends just the email you type to the configured form service.
  Nothing else leaves the device.
- Android permissions: notifications, receive-boot-completed (to restore
  reminders after a reboot) and internet (for that optional signup).
- PDFs are generated on-device and leave it only when you choose to share.
- Attendance marks can be exported and re-imported as CSV from Settings.
- Uninstalling the app removes its local data. There is no cloud sync - export
  a report before switching phones.

## Contributing

BunkSafe is MIT licensed and open to contributions of every kind - code,
design, docs, bug reports and feature ideas.

- **Found a bug?** [Open an issue](https://github.com/karfa113/BunkSafe/issues)
  with what you expected, what happened, and your device/Android version.
- **Have an idea?** Suggest it in Issues first so it can be discussed.
- **Want to code?**

  ```bash
  # fork the repo, then:
  git clone https://github.com/<you>/BunkSafe.git
  cd BunkSafe
  git checkout -b feat/my-idea
  flutter pub get
  # ... make your change ...
  flutter analyze && flutter test
  git commit -m "feat: describe the change"
  git push origin feat/my-idea
  ```

  Then open a pull request describing the *why*, not just the *what*.

- Look for
  [good first issues](https://github.com/karfa113/BunkSafe/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22).
- Keep changes focused, match the existing sticker-book style, and make sure
  `flutter analyze` stays clean and tests pass.

## Product page

A static product page lives in [`docs/`](docs/index.html) - features, download,
setup, contribution guide, privacy and FAQ. It is deployed with GitHub Pages
(repo Settings → Pages → Deploy from branch → `main` / `docs`) at
`https://karfa113.github.io/BunkSafe/`.

Open `docs/index.html` directly in a browser to preview it locally.

## Roadmap ideas

- Full JSON backup / restore (CSV already covers attendance marks)
- Multi-device sync
- Per-subject detail screen with attendance history and trend
- Notification quick actions (mark from the notification)
- Editing extra classes (today only deletion is supported)
- Global "mark all unmarked past classes" helper
- More widget sizes and a Wear OS tile

## License & branding

Code is released under the [MIT License](LICENSE) - you're welcome to read,
learn from, and build on it.

The name **BunkSafe**, the logo and the visual identity are **not** covered by
the MIT license. Please rename and rebrand any fork before redistributing or
publishing.

## Author

Built solo by **Monojit Karfa**.

<div align="center">

<sub>Made with Flutter · Attendance math never leaves your device.</sub>

</div>
