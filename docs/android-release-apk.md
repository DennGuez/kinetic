# Android release APK

This project is set up to build a shareable Android APK signed with a local release keystore.

## 1. Create a local keystore

Run this on your machine and keep the keystore outside the repo:

```bash
keytool -genkeypair \
  -v \
  -keystore /absolute/path/to/kinetic-release.jks \
  -alias kinetic \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

## 2. Create `android/key.properties`

Copy the example file:

```bash
cp android/key.properties.example android/key.properties
```

Then update it with your real local values:

```properties
storeFile=/absolute/path/to/kinetic-release.jks
storePassword=your-store-password
keyAlias=kinetic
keyPassword=your-key-password
```

`android/key.properties` is ignored by git and should stay local.

## 3. Build the release APK

Use the current Supabase environment from `.env`:

```bash
flutter build apk --release --dart-define-from-file=.env
```

Expected output:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 4. Install on a physical Android device

Example:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Notes

- This build is a universal APK, not `split-per-abi`.
- The app uses the current `.env` at build time.
- Login, deep links, local notifications, and offline-first storage should behave the same as in debug builds.
