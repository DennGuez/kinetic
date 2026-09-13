# Kinetic

Kinetic is a Flutter gym tracker focused on fast workout logging, routines,
local-first data, and Supabase-backed account sync.

## Features

- Email/password authentication with Supabase Auth.
- Offline-first workout and routine storage using Drift and SQLite.
- Routine planning by weekday.
- Workout session logging with exercises, sets, reps, and weights.
- Local notifications for workout reminders.
- Supabase migrations for profiles, routines, exercises, and workout archives.

## Requirements

- Flutter SDK matching the version in `pubspec.yaml`.
- A Supabase project.
- Android Studio or Xcode if you plan to build native releases.

## Environment

Create a local `.env` file from the example:

```bash
cp .env.example .env
```

Fill it with your Supabase project values:

```properties
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_ANON_KEY=your-anon-key
```

The app reads these values at compile time, so run or build with:

```bash
flutter run --dart-define-from-file=.env
```

`.env` is intentionally ignored by Git. Do not commit service-role keys,
database passwords, signing passwords, or production secrets.

## Setup

Install dependencies:

```bash
flutter pub get
```

Generate Drift/Riverpod code after changing annotated providers or database
tables:

```bash
dart run build_runner build
```

Run static analysis:

```bash
flutter analyze
```

Run tests:

```bash
flutter test
```

## Supabase

Apply the SQL files in `supabase/migrations` to your Supabase project in
timestamp order. The migrations enable row-level security and include
owner-based policies for user data.

Only the public Supabase URL and anon key belong in the Flutter client. Keep
`service_role` and database credentials outside the app and outside Git.

## Android Release

Android release signing uses a local `android/key.properties` file. Copy the
example and point it at a keystore kept outside the repository:

```bash
cp android/key.properties.example android/key.properties
```

See `docs/android-release-apk.md` for the full APK build flow.

## Git Safety

Before publishing, verify that local-only files are not staged:

```bash
git status --short
git check-ignore -v .env android/key.properties
```
