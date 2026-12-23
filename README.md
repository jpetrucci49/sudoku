<div align="center">

# Sudoku

**A clean, cross-platform Sudoku game built from a single codebase.**

![Status](https://img.shields.io/badge/status-work%20in%20progress-orange)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-working-brightgreen?logo=apple&logoColor=white)
![Android](https://img.shields.io/badge/Android-working-brightgreen?logo=android&logoColor=white)
![Web](https://img.shields.io/badge/Web-working-brightgreen?logo=googlechrome&logoColor=white)
![Desktop](https://img.shields.io/badge/Desktop-macOS%20working-yellowgreen?logo=windowsterminal&logoColor=white)

</div>

---

## About

One shared [Flutter](https://flutter.dev) codebase that runs on **iOS, Android, web, and desktop**. This project is a **work in progress**, built to practice:

- **Cross-platform development**: one app that feels native on phones, browsers, and computers
- **Algorithms**: puzzle generation and backtracking search
- **Testing**: unit tests for the core game logic

> [!NOTE]
> The core game is playable: generated puzzles in three difficulties, touch/mouse/keyboard input, conflict highlighting, pencil marks, hints, undo/redo, a mistake counter, a timer with pause, best times, saved progress, and optional sync across devices. See the roadmap for what's still to come.

## Planned features

| Feature | Description |
| --- | --- |
| **Runs everywhere** | iOS, Android, web, and desktop from one shared codebase |
| **Interactive board** | 9x9 grid with touch, mouse, and keyboard input |
| **Puzzle generation** | Easy, medium, and hard difficulty levels |
| **Real-time validation** | Highlights conflicts in rows, columns, and 3x3 boxes |
| **Solver and hints** | Backtracking solver that can complete a puzzle or give a hint |
| **Pencil marks** | Track candidate numbers in each cell |
| **Undo and mistakes** | Undo/redo any move, with a count of wrong entries |
| **Timer and saved progress** | Pause anytime, beat your best time, and resume a game on any device |
| **Themes** | Light and dark modes, or follow the system setting |
| **Unit tests** | Coverage for validation, solver, and generator logic |

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install). Run `flutter doctor` to check which platforms your machine can build for.

```sh
flutter pub get
flutter run -d chrome   # web
flutter run -d macos    # desktop (use windows or linux on those systems)
flutter run             # pick from connected devices and simulators
```

Run the tests:

```sh
flutter test
```

### Cross-device sync (optional)

Signed-in players sync their game in progress and best times through [Supabase](https://supabase.com), using an emailed sign-in code. Without Supabase settings the app runs offline only and hides the sync button.

1. Create a Supabase project, then run [`supabase/schema.sql`](supabase/schema.sql) in its SQL editor.
2. Under **Authentication → Emails → Templates**, include `{{ .Token }}` in both the **Confirm signup** and **Magic Link** emails so they contain the sign-in code. New players get the first, returning players the second.
3. Copy [`supabase.json.example`](supabase.json.example) to `supabase.json` (ignored by git) and fill in the project URL and publishable key from **Project Settings → API Keys**.
4. Pass the settings when running or building:

```sh
flutter run -d chrome --dart-define-from-file=supabase.json
flutter build apk --dart-define-from-file=supabase.json
```

### App icon and launch screen

The icon is drawn by a script, so it stays sharp at every size. After changing it, regenerate the files for each platform:

```sh
python3 tool/generate_icons.py           # needs Pillow (pip install pillow)
dart run flutter_launcher_icons          # config: flutter_launcher_icons.yaml
dart run flutter_native_splash:create    # config: flutter_native_splash.yaml
```

Then review the diff. `flutter_launcher_icons` sets `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon` in `ios/Runner.xcodeproj/project.pbxproj` (it should stay `YES`), and `flutter_native_splash` re-indents `ios/Runner/Info.plist`. Revert both.

### iOS and macOS builds

Requires Xcode (with the iOS platform installed) and [CocoaPods](https://cocoapods.org) (`brew install cocoapods`).

```sh
flutter build macos                  # build/macos/Build/Products/Release/Sudoku.app
flutter run -d "iPhone 18 Pro"       # iOS Simulator (use `flutter devices` for names)
flutter build ios                    # real devices; needs an Apple ID set up in Xcode
```

### Android release builds

```sh
flutter build apk          # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle    # .aab for the Play Store
```

Release builds are signed with the debug key unless `android/key.properties` exists. To sign with your own key, create an upload keystore and copy [`android/key.properties.example`](android/key.properties.example) to `android/key.properties` with its details. Both files stay out of git.

```sh
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## Project structure

```text
sudoku/
├── lib/          # App source (Dart)
├── test/         # Unit and widget tests
├── assets/icon/  # App icon and launch screen images
├── tool/         # Scripts, such as the icon generator
├── supabase/     # Database schema for sync
├── android/      # Platform runners
├── ios/
├── linux/
├── macos/
├── web/
├── windows/
└── pubspec.yaml  # Dependencies and app metadata
```

## Roadmap

- [x] Choose a cross-platform framework (Flutter)
- [x] Render a 9x9 board
- [x] Touch, mouse, and keyboard input
- [x] Real-time conflict validation
- [x] Puzzle generation with difficulty levels
- [x] Backtracking solver
- [x] Hint system
- [x] Pencil marks
- [x] Timer and saved progress on each device
- [x] Undo/redo, mistake counter, and best times
- [ ] Sync progress across devices
  - [x] Email sign-in and sync through Supabase
  - [ ] Hosted Supabase project for release builds
- [x] Light and dark themes
- [ ] Builds for iOS, Android, web, and desktop
  - [x] Android and web
  - [x] iOS (simulator) and macOS
  - [ ] Publish to the App Store and Play Store
  - [ ] Windows and Linux
- [x] Unit tests for validation, solver, and generator
