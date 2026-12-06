# Building & Releasing Android — Matnbebin

## 1. Prerequisites

- **Flutter:** `3.47.7` (stable) or newer
- **Android SDK:** `compileSdk = 37`, `targetSdk = 35`, `minSdk = 26`, `ndkVersion = "29.0.14206865"` (aligned across `:app` and plugin subprojects in `android/build.gradle.kts`)
- **JDK:** JDK 17+ (verified with Android Studio JBR / OpenJDK 25.0.4; `android/gradle.properties` includes `-Djdk.tls.namedGroups=x25519,secp256r1` to keep TLS 1.3 ClientHello compatible across Cloudflare/middleboxes)
- **Android SDK Licenses:** Accepted in SDK (`android-sdk-license`); if `cmdline-tools` is missing in `flutter doctor`, install `cmdline-tools;latest` via Android Studio SDK Manager before accepting new licenses:
  ```powershell
  flutter doctor --android-licenses
  ```

---

## 2. Generate Code & Verify Tests

```powershell
flutter pub get
flutter gen-l10n
dart run pigeon --input pigeons/native_bridge.dart
dart analyze --fatal-infos
flutter test
```

---

## 3. Build Commands

- **Universal Release APK (verified output at `build/app/outputs/flutter-apk/app-release.apk`):**
  > Note: Currently `release` uses debug signing in `android/app/build.gradle.kts` for convenient sideload testing. Configure your release keystore in `android/key.properties` and update `signingConfigs.release` before Play Store upload.
  ```powershell
  $env:JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"
  flutter build apk --release
  ```
- **Split-per-ABI APKs (smaller per-device downloads, e.g., `arm64-v8a`):**
  ```powershell
  flutter build apk --release --split-per-abi
  ```
- **Release App Bundle (for Google Play):**
  ```powershell
  flutter build appbundle --release
  ```

---

## 4. Google Play Console Compliance Checklist

When submitting Matnbebin to Google Play, declare the following accurately in **App Content**:

1. **Foreground Service Permissions:**
   - `FOREGROUND_SERVICE_MEDIA_PROJECTION`: Used strictly when user taps **Start Subtitles** to capture device playback audio via `AudioPlaybackCaptureConfiguration` for real-time accessibility/translation subtitles. Include a short screen-recorded video demonstrating user consent and notification controls.
   - `FOREGROUND_SERVICE_MICROPHONE`: Used when user chooses Microphone fallback mode or plays apps that block internal playback capture.
2. **Display Over Other Apps (`SYSTEM_ALERT_WINDOW`):**
   - Renders the movable, lockable live subtitle card over video apps.
3. **Optional Permissions (`PACKAGE_USAGE_STATS`, `BIND_NOTIFICATION_LISTENER_SERVICE`):**
   - Requested only with user explanation on the Compatibility screen for app-switch prompts and Play/Pause sync without using `AccessibilityService`.
4. **Data Safety Form:**
   - Reflects that audio is sent only to the user-configured Cloud provider after explicit consent, is not stored on Matnbebin servers, and transcript history is disabled by default.
