# Lengoal

The Lengoal learner app for Android and iOS, built with Flutter.

Lengoal is an exam-prep platform. Learners set a goal (an exam and a target
date), find classes by educators, enrol (free or paid), join live classes,
watch replays, read class materials and talk to their classmates. The app
works alongside the Lengoal web app and uses the same backend.

---

## Contents

- [Features](#features)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Flavors](#flavors)
- [Project structure](#project-structure)
- [Code generation](#code-generation)
- [Testing](#testing)
- [Code style](#code-style)
- [Translations](#translations)
- [How the project was created](#how-the-project-was-created)
- [License](#license)

---

## Features

- **Accounts:** sign-up with email verification (OTP), login, "keep me signed
  in", password reset and change password, profile editing with a photo.
- **Goal setup:** pick a category, an exam, a level or subjects and a target
  date. The dashboard follows the selected goal, and you can swipe between
  goals.
- **Explore:** categories, ongoing and upcoming classes, top educators and
  educator profiles.
- **Classes:** class details (overview, schedule, materials, discussion),
  saved classes, search and filters.
- **Enrolment:** free classes in one tap, paid classes through Paystack.
- **Live classes:** video and audio through LiveKit, raise hand, reactions,
  in-room chat, a people list, full screen and pinch-to-zoom.
- **Replays and materials:** a video player for recorded classes, and in-app
  viewers for PDF, Office, image and text files. Materials are view-only.
- **Class chat:** a group chat per class with replies, @mentions, edits,
  deletes, attachments, drafts and unread markers.
- **Appearance:** light, dark or system theme.

---

## Tech stack

| Area                 | Package                                                                                                                                                                                                                                                                                             |
|----------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| State management     | [flutter_bloc](https://pub.dev/packages/flutter_bloc) (Bloc and Cubit), [equatable](https://pub.dev/packages/equatable)                                                                                                                                                                             |
| Navigation           | [go_router](https://pub.dev/packages/go_router)                                                                                                                                                                                                                                                     |
| Dependency injection | [get_it](https://pub.dev/packages/get_it)                                                                                                                                                                                                                                                           |
| Networking           | [dio](https://pub.dev/packages/dio), [pretty_dio_logger](https://pub.dev/packages/pretty_dio_logger) (development only)                                                                                                                                                                             |
| Error handling       | [fpdart](https://pub.dev/packages/fpdart) (`Either<Failure, T>`)                                                                                                                                                                                                                                    |
| Live video           | [livekit_client](https://pub.dev/packages/livekit_client)                                                                                                                                                                                                                                           |
| Payments             | Paystack checkout in [webview_flutter](https://pub.dev/packages/webview_flutter)                                                                                                                                                                                                                    |
| Secure storage       | [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)                                                                                                                                                                                                                           |
| Files and media      | [pdfrx](https://pub.dev/packages/pdfrx) (pinned to 2.6.6), [video_player](https://pub.dev/packages/video_player), [cached_network_image](https://pub.dev/packages/cached_network_image), [image_picker](https://pub.dev/packages/image_picker), [file_picker](https://pub.dev/packages/file_picker) |
| Config               | [flutter_dotenv](https://pub.dev/packages/flutter_dotenv)                                                                                                                                                                                                                                           |
| Code generation      | [flutter_gen](https://pub.dev/packages/flutter_gen_runner) (assets), Flutter's `gen-l10n` (translations)                                                                                                                                                                                            |
| Linting              | [very_good_analysis](https://pub.dev/packages/very_good_analysis), [bloc_lint](https://pub.dev/packages/bloc_lint)                                                                                                                                                                                  |
| Testing              | [flutter_test](https://api.flutter.dev/flutter/flutter_test/flutter_test-library.html), [bloc_test](https://pub.dev/packages/bloc_test), [mocktail](https://pub.dev/packages/mocktail)                                                                                                              |

---

## Getting started

### 1. Install the tools

- [FVM](https://fvm.app) (Flutter Version Management). The project pins its
  Flutter version in `.fvmrc`, and every command below goes through `fvm` so
  everyone uses the same version.
- Android Studio (for the Android SDK and an emulator), and Xcode on a Mac
  for iOS.

### 2. Get the code and packages

```sh
git clone <repository-url>
cd lengoal
fvm install
fvm flutter pub get
```

### 3. Add the environment files

Each flavor reads its settings from a `.env` file in the project root. These
files are **not** in git, because they differ per environment. Each build
only contains its own flavor's file (set in `pubspec.yaml`), so a development
build never carries the production settings. Ask a team
member for the values, then create the three files:

```
.env.development
.env.staging
.env.production
```

Each file holds:

```sh
BASE_URL=        # backend base URL (required)
API_KEY=         # API key, if the environment needs one
LIVEKIT_URL=     # LiveKit server URL for live classes
```

In debug builds the app stops at launch with an error if `BASE_URL` is
missing. Release builds don't check it, so double-check the file before
building one.

### 4. Run the app

```sh
fvm flutter run --flavor development -t lib/main_development.dart
```

On some machines the Android build stops on a dependency version check. If it
does, add `--android-skip-build-dependency-validation` to the command.

To judge animations and scrolling, use a profile build, because debug builds
stutter:

```sh
fvm flutter run --profile --flavor development -t lib/main_development.dart
```

---

## Flavors

The app has three flavors. Each has its own entry point, its own `.env` file
and its own app ID, so all three can be installed on one phone side by side.

| Flavor      | Entry point                 | Config             | Android app name | App ID suffix |
|-------------|-----------------------------|--------------------|------------------|---------------|
| development | `lib/main_development.dart` | `.env.development` | [DEV] Lengoal    | `.dev`        |
| staging     | `lib/main_staging.dart`     | `.env.staging`     | [STG] Lengoal    | `.stg`        |
| production  | `lib/main_production.dart`  | `.env.production`  | Lengoal          | none          |

Network logging (requests and responses printed in the terminal) is on in
development and staging, and off in production.

Build a debug APK:

```sh
fvm flutter build apk --debug --flavor development -t lib/main_development.dart
```

Release builds need the signing key, which is kept outside the repository.

---

## Project structure

```
lib/
├── app/          # The root widget: theme, router, localisation
├── core/         # Shared building blocks
│   ├── di/           # get_it registrations (injector.dart)
│   ├── env/          # Reads the .env file for the current flavor
│   ├── error/        # Exceptions and Failures
│   ├── motion/       # Shared animations (Entrance, Pressable, Shimmer)
│   ├── network/      # ApiClient, interceptors, auth endpoints
│   ├── router/       # go_router setup, route names and paths
│   ├── storage/      # Secure storage
│   ├── theme/        # Colours, text styles, spacing, light and dark themes
│   ├── utils/        # Validators, date parsing, extensions
│   └── widgets/      # Shared widgets (AppButton, AppTextField, ErrorView...)
├── features/     # One folder per feature
│   ├── auth/
│   ├── chats/
│   ├── classes/
│   ├── dashboard/
│   ├── explore/
│   ├── goal_setup/
│   ├── payments/
│   ├── profile/
│   ├── community/    # On hold
│   └── practice/     # On hold
├── gen/          # Generated asset classes (do not edit)
├── l10n/         # Translations (arb files) and the generated code
├── bootstrap.dart
└── main_<flavor>.dart
```

### Architecture

Each feature follows clean architecture, split into three layers:

```
features/<feature>/
├── data/           # Talks to the API
│   ├── datasources/    # API calls
│   ├── models/         # JSON → Dart (fromJson), extending the entities
│   └── repositories/   # Implements the domain's repository
├── domain/         # Plain Dart, no Flutter and no API
│   ├── entities/       # The app's own data types
│   ├── repositories/   # Interfaces (what data the feature needs)
│   └── usecases/       # One action each, e.g. GetClassUseCase
└── presentation/   # What the user sees
    ├── bloc/           # Blocs and Cubits (screen state)
    ├── models/         # View models and display helpers
    ├── pages/          # Full screens
    └── widgets/        # Pieces of screens
```

A request flows one way, and the result comes back the same way:

```
page → bloc/cubit → use case → repository → datasource → API
```

- **Pages never call the API.** They talk to a bloc or cubit, which calls a
  use case.
- **Repositories return `Either<Failure, T>`.** A screen gets either an error
  it can show or the data. It never has to catch an exception.
- **Everything is wired in one place,** `lib/core/di/injector.dart`, using
  get_it. Pages ask for their bloc with `getIt<SomeCubit>()`.
- **Shared code never depends on a feature.** Only the wiring files
  (`core/di` and `core/router`) know about features.

### Working with the API

- Responses come in an envelope: `{ succeeded, message, data }`. A failure can
  arrive as HTTP 200 with `succeeded: false`, so datasources always check it.
- Server dates are UTC, but often without the `Z`. Parse them with
  `parseServerDate` in `lib/core/utils/server_date.dart`, never with
  `DateTime.parse`.
- The full API spec is at `<BASE_URL>/swagger/api/swagger.json`.

---

## Code generation

Generated files are not edited by hand. Run these after changing their inputs:

```sh
# After editing lib/l10n/arb/*.arb (translations)
fvm flutter gen-l10n

# After adding or removing files in assets/ (creates lib/gen/assets.gen.dart)
fvm dart run build_runner build --delete-conflicting-outputs
```

---

## Testing

```sh
fvm flutter test
```

Tests don't use the `.env` files. They load fixed, fake settings from
`test/helpers/test_env.dart`, so they never reach a real server.

| Folder                 | What it covers                                                                                                                                                |
|------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `test/app/`            | The app starts and shows its first screen                                                                                                                     |
| `test/responsiveness/` | Key screens and cards at 320 to 768dp widths, in landscape, at 100%, 130% and 200% text size, and with the keyboard open. Any layout overflow fails the test. |
| `test/helpers/`        | Shared test setup (`pumpApp`)                                                                                                                                 |

Some features rely on a real device or server, such as live classes,
payments, the camera and file pickers. Test those by hand on a phone.

---

## Code style

- **Lint rules:** `very_good_analysis` plus `bloc_lint`. Check with
  `fvm flutter analyze`.
- **Formatting:** 80 characters per line. Format after every change:
  ```sh
  fvm dart format --line-length=80 lib test
  ```
- **Bloc lint:** `fvm dart run bloc_tools:bloc lint .`
- **Constructors:** use the primary-constructor style the analyzer suggests
  (`const new({...})`, and `const new named({...})` for named ones).
- **Strings:** never hardcode text in widgets. See [Translations](#translations).
- **Colours and fonts:** take them from the theme (`context.colors`,
  `context.textTheme`) so dark mode works. Inter is used for headings, titles
  and buttons, and Manrope for body text.
- **Layout:** every screen must work at 320dp wide, in landscape, at 200%
  text size and with the keyboard open.

---

## Translations

The app supports English (`en`) and Spanish (`es`). Strings live in
`lib/l10n/arb/app_en.arb` and `lib/l10n/arb/app_es.arb`.

To add a string:

1. Add the key to **both** files:

   ```json
   "chatsReply": "Reply",
   "@chatsReply": { "description": "Long-press menu option on a chat message" }
   ```

2. Generate the code: `fvm flutter gen-l10n`

3. Use it in a widget:

   ```dart
   Text(context.l10n.chatsReply)
   ```

To add a new language, add an `app_<code>.arb` file to `lib/l10n/arb/` and
add the language code to `CFBundleLocalizations` in `ios/Runner/Info.plist`.

---

## License

This is private code. All rights reserved. Do not copy or share it without
permission.
