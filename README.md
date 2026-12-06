# Matnbebin

**Live Intelligent Subtitles & Contextual Audio Translation for Android & iOS**

> **Proprietary Software — All Rights Reserved**  
> **Copyright © 2026 Parsgrand (پارسگرند)** • `info@parsgrand.ir`  
> Official Android installers are available for end-user download in [**GitHub Releases**](https://github.com/parsphoenix/matnbebin/releases). Source code visibility is strictly for ownership record; **no permission is granted** to use, copy, modify, distribute, or deploy the source code or assets without prior express written authorization from the owner. See [LICENSE](LICENSE).

## Download (Android)

- **Latest Release:** [`Matnbebin-v1.0.0.apk`](https://github.com/parsphoenix/matnbebin/releases/tag/v1.0.0) (Universal APK, Android 8.0+ / API 26+, Android 10+ recommended for internal playback capture)
- **SHA-256:** `B96394E1EBB88BDD39B0A46E1CBE0B2D47E078B12DE513234B8AB3490BDE301D`

Matnbebin captures spoken audio from playing videos or live surroundings (within each operating system's real security boundaries), transcribes speech in real time, detects the spoken language automatically, translates it contextually preserving speaker tone and terminology, and renders customizable subtitles.

---

## Core Features

- **Live Bilingual & Translated Subtitles:** Original, Translated, or Bilingual modes with 2- or 3-line readability, overlap deduplication, and full English (LTR) + Persian (RTL) mixed-bidi rendering.
- **Provider-Agnostic AI Architecture:** Switch seamlessly between Google Gemini (`gemini-3.5-transcribe`, `gemini-3.8-flash`, `gemini-4-carbon`), OpenAI (`gpt-transcribe`, `gpt-4.1-mini`), Deepgram (`nova-3`), Custom OpenAI-compatible gateways, **On-Device OS Speech + Google ML Kit offline translation**, and a future **Matnbebin Managed Backend Gateway** (Phase 2).
- **Android Native Engine (Kotlin):** `MediaProjection` + `AudioPlaybackCapture` inside a `mediaProjection` Foreground Service, lightweight native `WindowManager` draggable/resizable/lockable subtitle overlay, Play-compliant `UsageStatsManager` + `MediaSessionManager` monitor, and Android Keystore security.
- **iOS Native Engine (Swift):** Honest App Store–compliant implementation using `RPBroadcastUploadExtension` (`ReplayKit`) + App Group ring buffer, Picture-in-Picture (`AVPictureInPictureController` + `AVSampleBufferDisplayLayer`), `ActivityKit` Live Activities, `AVAudioEngine` + `SFSpeechRecognizer`, and iOS Keychain.
- **Privacy by Design:** Explicit Cloud consent modal before sending audio, transcript history OFF by default, zero credentials in source code or logs, and transient in-RAM audio buffers.
- **Resource Intelligence:** Adaptive VAD silence gating, automatic thermal throttling, Battery Saver mode, and Wi-Fi-to-Cellular transition alerts.

---

## Tech Stack

- **Flutter** `3.47.7` / **Dart** `3.13.5`
- **State Management:** `flutter_riverpod` (`^3.5.0`)
- **Routing:** `go_router` (`^18.1.5`)
- **Type-Safe Native IPC:** `pigeon` (`^30.0.4`) + `EventChannel`
- **Localization:** `flutter_localizations` + `intl` (`lib/l10n/app_en.arb`, `lib/l10n/app_fa.arb`)
- **Networking & Storage:** `dio` (`^5.11.1`), `flutter_secure_storage` (`^11.2.0`), `shared_preferences` (`^2.5.6`), `sqflite` (`^2.4.6`)
- **On-Device ML:** `google_mlkit_language_id` (`^1.0.3`), `google_mlkit_translation` (`^1.0.3`)
- **Native Layers:** Android Kotlin (`minSdk 26`, `targetSdk 35`, `compileSdk 36`) & iOS Swift (`iOS 16.1+`)

---

## Project Structure

```text
matnbebin/
├── lib/
│   ├── app/                  # App root, GoRouter (15 screens), Riverpod wiring
│   ├── domain/               # Pure entities, repository & AI provider contracts
│   ├── application/          # Session orchestrator, resource policy, error recovery
│   ├── ai_services/          # VAD, WAV encoder, stabilizer, Gemini/OpenAI/Deepgram/MLKit
│   ├── data/                 # Keystore/Keychain vault, settings, SQLite transcripts
│   ├── platform/             # Pigeon generated bridge + native stream wrapper
│   ├── infrastructure/       # Redacting logger, Dio backoff factory, resource monitor
│   ├── l10n/                 # English (LTR) and Persian (RTL) ARB localization
│   └── ui/                   # Dark/Light/Auto themes, widgets, and all 15 screens
├── android/                  # Kotlin Foreground Service, AudioPlaybackCapture, Overlay
├── ios/                      # Swift HostApi, PiP renderer, Live Activity, BroadcastExtension
├── pigeons/                  # Pigeon contract schema (native_bridge.dart)
└── test/                     # Unit, Widget/UI, and Controller integration tests
```

---

## Quick Start

1. **Install dependencies and generate localizations & Pigeon bindings:**
   ```bash
   flutter pub get
   flutter gen-l10n
   dart run pigeon --input pigeons/native_bridge.dart
   ```
2. **Run static analysis and automated tests:**
   ```bash
   dart analyze --fatal-infos
   flutter test
   ```
3. **Run the app:**
   ```bash
   flutter run
   ```

---

## Platform Limitations (Transparent Summary)

- **Android:** Internal playback capture requires Android 10 (API 29)+ and per-session `MediaProjection` approval. Third-party apps that set `android:allowAudioPlaybackCapture="false"` or stream DRM-protected video block internal capture; Matnbebin detects zeroed buffers and lets you switch to Microphone mode.
- **iOS:** iOS prohibits drawing floating windows over other apps and prohibits silent capture of other apps' audio. Matnbebin provides ReplayKit Screen Broadcast (`RPBroadcastUploadExtension`) paired with Picture-in-Picture (`AVPictureInPictureController`), Live Activities, and In-App Live Mode.

---

## Complete Documentation

- [Technical Feasibility Study](TECHNICAL_FEASIBILITY.md)
- [Architecture Overview](ARCHITECTURE.md)
- [API & Provider Setup](API_SETUP.md)
- [Privacy Policy & Data Handling](PRIVACY.md)
- [Android Build & Play Store Guide](BUILD_ANDROID.md)
- [iOS Build & Xcode Extension Guide](BUILD_IOS.md)
- [Testing Guide](TESTING.md)
- [Product Roadmap & Phase 2 Backend Contract](ROADMAP.md)

---

## Ownership & License

- **Owner:** Parsgrand (پارسگرند)
- **Contact:** `info@parsgrand.ir`
- **License:** Proprietary — All Rights Reserved ([LICENSE](LICENSE))

All source code, documentation, and assets in this repository are strictly proprietary. Unauthorized use, copying, modification, distribution, or deployment of the source code is prohibited without prior written permission from **Parsgrand**. Official compiled binaries downloaded from [GitHub Releases](https://github.com/parsphoenix/matnbebin/releases) are licensed solely for personal end-user installation without modification or redistribution.
