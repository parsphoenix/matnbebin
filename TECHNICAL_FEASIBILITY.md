# Technical Feasibility Study — Matnbebin

**Date:** December 5, 2026  
**Target Platforms:** Android & iOS (Flutter 3.47.7 / Dart 3.13.5 + Kotlin + Swift)  
**Purpose:** Honest, verified OS capability evaluation before architectural commitment and implementation.

---

## 1. Executive Summary

**Matnbebin** aims to capture audio from videos and media playing on the device, transcribe speech in real time, detect the spoken language, translate it contextually, and display readable subtitles over or alongside playback.

Mobile operating systems impose strict security, privacy, background-execution, and store-policy boundaries around capturing another app's audio and drawing UI over other apps. **Android** and **iOS** therefore have fundamentally different operational envelopes:

- **Android (API 29+ / Android 10+)** natively supports capturing other apps' playback audio (`AudioPlaybackCaptureConfiguration` + `MediaProjection` inside a `mediaProjection` Foreground Service) and drawing a movable floating subtitle overlay (`SYSTEM_ALERT_WINDOW`) over third-party apps—**provided** the target app has not opted out (`allowAudioPlaybackCapture="false"`) and the content is not DRM-protected.
- **iOS (iOS 16.1+)** **does not permit** drawing overlays over third-party apps and **does not permit** silent background audio capture from another app. The only App Store–compliant system audio capture path is user-initiated ReplayKit screen/audio broadcast (`RPBroadcastUploadExtension`), paired with **Picture-in-Picture (`AVPictureInPictureController` + `AVSampleBufferDisplayLayer`)**, **Live Activities (`ActivityKit`)**, and **in-app live microphone/media captioning**.

Matnbebin must never fake unsupported capabilities: platform limits are surfaced transparently in onboarding, compatibility status, subtitle UI, and Help documentation.

---

## 2. Platform Capability Matrix

### 2.1 Android Capabilities & Constraints

| Capability | Technical Mechanism | Real Behavior & Limits |
| :--- | :--- | :--- |
| **Capture other apps' audio** | `MediaProjection` + `AudioPlaybackCaptureConfiguration` + `AudioRecord` (16 kHz PCM16 mono) | **Supported on Android 10 (API 29)+.** Requires explicit user consent dialog (`createScreenCaptureIntent()`) per session. **Blocked** when target app sets `android:allowAudioPlaybackCapture="false"` (default `false` for apps targeting Android 9 unless opted in; opt-out allowed on API 29+), or during DRM playback (`USAGE_MEDIA` with protected output), or during voice calls. |
| **Microphone / ambient audio** | `AudioRecord` (`MediaRecorder.AudioSource.VOICE_RECOGNITION` / `MIC`) | Supported across all versions with `RECORD_AUDIO` runtime permission and `microphone` Foreground Service type. Used as fallback when target app blocks playback capture or user chooses ambient mode. |
| **Floating overlay over other apps** | Native Android `WindowManager` (`TYPE_APPLICATION_OVERLAY`) inside Foreground Service | **Supported.** Allows dragging, width adjustment, 2–3 line layout, Top/Middle/Bottom/Custom positioning, safe margins, lock toggle, and interactive app-switch prompt without spawning a second FlutterEngine. Requires `SYSTEM_ALERT_WINDOW` special app access. |
| **Background execution** | Foreground Service with `android:foregroundServiceType="mediaProjection|microphone"` | **Mandatory on Android 14 (API 34)+.** Must call `startForeground()` with explicit service type *after* receiving `MediaProjection` consent token. On Android 15 (API 35)+, `mediaProjection` FGS cannot start from `BOOT_COMPLETED`. Requires `POST_NOTIFICATIONS` on Android 13+. |
| **Pause / Play detection** | `MediaSessionManager.OnActiveSessionsChangedListener` / `MediaController.Callback` (`PlaybackState.STATE_PAUSED` / `STATE_PLAYING`) + RMS Silence VAD | **Partially supported:** `MediaSessionManager.getActiveSessions` requires Notification Listener access (`BIND_NOTIFICATION_LISTENER_SERVICE`). Without Notification Listener permission, Matnbebin uses energy/VAD silence detection + audio energy drop fallback to pause transcription cleanly without erasing existing subtitles. |
| **Foreground app-change detection** | `UsageStatsManager` (`PACKAGE_USAGE_STATS`) + `MediaSessionManager` active session package change | **`AccessibilityService` avoided** for Google Play compliance: Google Play rejects apps using `AccessibilityService` purely for app-switching monitoring unless the app's primary purpose is disability assistance. `UsageStatsManager` polls with ~1–2 s batching delay when granted `PACKAGE_USAGE_STATS`; if denied, user can switch/pause via the persistent overlay control pill or notification actions. |

### 2.2 iOS Capabilities & Constraints

| Capability | Technical Mechanism | Real Behavior & Limits |
| :--- | :--- | :--- |
| **Overlay over other apps** | **Not permitted by iOS.** | **Unavailable.** iOS sandboxing forbids drawing windows above third-party apps. Matnbebin explicitly states this limitation and provides permitted alternatives below. |
| **Capture other apps' audio** | `ReplayKit` (`RPSystemBroadcastPickerView` + `RPBroadcastUploadExtension`) | **Conditionally supported (user-initiated per session).** User taps the system Broadcast Picker and selects Matnbebin. System delivers `CMSampleBufferType.audioApp` buffers to the out-of-process extension. **Strict limits:** Extension RAM limit is ~50 MB (must stay lightweight: downsample to 16 kHz PCM16 mono and stream via App Group ring buffer + Darwin notification to container app). Protected DRM video audio (e.g., encrypted streams) is silenced by iOS. |
| **Display subtitles while switching apps** | 1) **Picture-in-Picture (`AVPictureInPictureController` + `AVSampleBufferDisplayLayer`)**<br>2) **Live Activity (`ActivityKit`)** on Dynamic Island / Lock Screen (iOS 16.1+) | **Permitted workarounds:** PiP renders a floating mini-window managed by iOS system UI when activated while Matnbebin is in foreground with properly configured `AVAudioSession` (`.playback` + `.mixWithOthers`). Live Activity shows status and recent short lines on Lock Screen / Dynamic Island (throttled to respect ActivityKit update budgets). |
| **In-app captioning & mic mode** | `AVAudioEngine` + `SFSpeechRecognizer` (`requiresOnDeviceRecognition`) / `SpeechAnalyzer` (iOS 26+) | **Fully supported inside Matnbebin.** Ideal for live speaker/ambient translation, device-to-device listening, and in-app media playback/review. |
| **Background audio rules** | App Store Guideline 2.5.4 | **Strict rule:** Do **not** declare `UIBackgroundModes = audio` unless actively playing audible media or running an active PiP session. `RPBroadcastUploadExtension` runs independently under ReplayKit's system lifecycle. |
| **Pause / Play & app switch detection** | Audio RMS silence detection + ReplayKit `broadcastPaused`/`broadcastResumed` + `AVAudioSession.interruptionNotification` | iOS does **not** expose which third-party app is currently in the foreground. Matnbebin detects audio silence/pause and ReplayKit extension lifecycle transitions instead, surfacing manual Quick Controls in PiP/Notification. |

---

## 3. Minimum Recommended OS Versions

| Platform | Minimum OS | Target / Recommended SDK | Rationale |
| :--- | :--- | :--- | :--- |
| **Android** | **Android 10 (API 29)** *(App installs on API 26+, but Internal Playback Capture requires API 29+)* | `minSdk = 26` (runtime gate API 29 for internal playback capture; API 26–28 mic-only mode), `compileSdk = 36`, `targetSdk = 35` | `AudioPlaybackCaptureConfiguration` was introduced in API 29. `flutter_secure_storage` v10 requires API 23+. Targeting API 35 ensures Google Play compliance with Foreground Service types and Play Console declarations. |
| **iOS** | **iOS 16.1** | Deployment Target `16.1` (progressive features for `18.0+` Translation framework and `26.0+` `SpeechAnalyzer`) | `ActivityKit` Live Activities require iOS 16.1+. `AVPictureInPictureController` with `AVSampleBufferDisplayLayer` (`canStartPictureInPictureAutomaticallyFromInline`) works reliably on iOS 15+. ReplayKit `RPBroadcastUploadExtension` audio capture is stable on iOS 16+. |

---

## 4. Required Permissions & Store Justification

### Android (`AndroidManifest.xml`)
- `INTERNET` / `ACCESS_NETWORK_STATE` — Cloud AI inference and connectivity-type switching detection (Wi-Fi vs Cellular warning).
- `RECORD_AUDIO` (Runtime) — Required by `AudioPlaybackCapture` / `AudioRecord` and microphone fallback mode.
- `FOREGROUND_SERVICE` & `FOREGROUND_SERVICE_MEDIA_PROJECTION` & `FOREGROUND_SERVICE_MICROPHONE` — Mandatory for Android 14+ persistent capture service; must be declared in Google Play Console App Content with demonstration video.
- `SYSTEM_ALERT_WINDOW` (Special App Access) — Movable floating subtitle overlay over video apps.
- `POST_NOTIFICATIONS` (Runtime, API 33+) — Persistent foreground controls and critical service/error alerts.
- `PACKAGE_USAGE_STATS` (Optional Special App Access) — Play-compliant app-switch detection without `AccessibilityService` policy risk.
- `BIND_NOTIFICATION_LISTENER_SERVICE` (Optional) — Precise third-party `MediaSession` Play/Pause detection; graceful VAD silence fallback if omitted.

### iOS (`Info.plist` & Entitlements)
- `NSMicrophoneUsageDescription` — In-app live speech capture / ambient translation.
- `NSSpeechRecognitionUsageDescription` — On-device Apple speech recognition (`SFSpeechRecognizer` / `SpeechAnalyzer`).
- App Group (`group.com.matnbebin.app`) — Shared ring buffer & IPC between `RPBroadcastUploadExtension` and host app.
- `NSSupportsLiveActivities` (`YES`) — Status and short caption display via `ActivityKit`.
- Background Mode `audio` **only** coupled with genuine `AVPictureInPictureController` playback session (compliant with App Store Guideline 2.5.4).

---

## 5. Selected Technical Solutions

1. **Cross-Platform Core & UI:** Flutter `3.47.7` + Dart `3.13.5`, `flutter_riverpod` `^3.4.3`, `go_router` `^18.1.5`, `flutter_localizations` + `intl` (EN/FA with complete RTL/LTR & mixed-bidi handling), `dio` `^5.11.1`, `sqflite` `^2.4.4+2`, `flutter_secure_storage` `^10.0.0`.
2. **Type-Safe Native Bridge:** `pigeon` (`^30.0.4`) generating typed Dart, Kotlin, and Swift protocols + `EventChannel` streams for high-frequency audio/subtitle/status events so UI never blocks.
3. **Android Native Engine (Kotlin):** Single `SubtitleForegroundService` combining `MediaProjection` + `AudioPlaybackCaptureConfiguration` (16 kHz PCM16 mono with RMS silence gating) and a native `WindowManager` `SubtitleOverlayController` (<5 MB RAM overhead, avoiding a heavy second FlutterEngine). On Android 13+ (API 33+), optional pipe to `SpeechRecognizer` (`EXTRA_AUDIO_SOURCE`) for on-device recognition when supported, plus `UsageStatsManager` + `MediaSessionManager` monitor.
4. **iOS Native Engine (Swift):** `MatnbebinBroadcastExtension` (`RPBroadcastUploadExtension`, <15 MB footprint) streaming PCM16 frames via App Group memory-mapped ring buffer to host app, `PipSubtitleController` (`AVPictureInPictureController` + `AVSampleBufferDisplayLayer`), `ActivityKit` Live Activity updates, and `AVAudioEngine` + `SFSpeechRecognizer` (`requiresOnDeviceRecognition`) for in-app mode.
5. **AI Pipeline (Provider-Independent):**
   - **VAD & Chunking:** Energy + adaptive noise-floor Voice Activity Detection (16 kHz mono) emitting overlapping speech frames and suppressing silent intervals.
   - **Speech Recognition Providers:**
     - Cloud: OpenAI (`gpt-transcribe` / `gpt-live-transcribe`), Google Gemini (`gemini-3.5-transcribe` / `gemini-3.8-flash`), Deepgram (`nova-3` streaming `language=multi` / REST `detect_language`), Custom OpenAI-Compatible / Future Matnbebin Managed Gateway.
     - On-Device: Native OS Speech (`SFSpeechRecognizer` on iOS, `SpeechRecognizer` API 33+ pipe/mic on Android).
   - **Language Detection:** Embedded ASR language metadata + `google_mlkit_language_id` + script/heuristic confidence validator; prompts user if confidence drops below threshold.
   - **Translation Engine (Decoupled):** Context-sliding-window translation preserving recent sentences, terminology, speaker tone, and style (`Smart Natural`, `Natural`, `Formal`, `Faithful`, `Specialist`) with configurable profanity handling. Backed by Cloud LLM adapters (Gemini `gemini-3.5-flash-lite` / `gemini-3.8-flash` / `gemini-4-carbon`, OpenAI, Custom Gateway) or On-Device `google_mlkit_translation` (+ Apple `Translation` framework on iOS 18+).
   - **Deduplication & Stability:** Partial vs final segment reconciliation using overlap prefix matching and rolling segment IDs so duplicate words never flicker onto the subtitle box.

---

## 6. Latency, Battery, Data, and Thermal Budgets

- **Target End-to-End Subtitle Latency:**
  - *Fast mode:* ~500–950 ms (short 0.8–1.2 s audio windows / streaming partial hypotheses + lightweight translation model).
  - *Balanced mode (default):* ~900–1600 ms (1.5 s VAD-aligned segments + contextual fast translation + overlap deduplication).
  - *Accurate mode:* ~1500–2800 ms (sentence-boundary VAD chunks + high-accuracy translation model).
- **Bandwidth Usage (Cloud Mode):**
  - Raw 16 kHz 16-bit mono PCM is ~32 KB/s (~1.9 MB/min during active speech; ~0 KB/s during silence thanks to VAD gating). WAV/chunk compression or streaming reduces active payload overhead further.
- **Battery & Thermal Protection:**
  - Silence gating halts network calls and inference within 600 ms of silence.
  - Thermal listener (`PowerManager.ThermalStatus` on Android, `ProcessInfo.thermalState` on iOS) automatically throttles chunk cadence / steps down quality tier when device hits `.moderate`/`.serious`/`.critical` thermal state.
  - Battery Saver mode limits concurrent requests, prefers Fast/On-device tier, and reduces overlay redraw rate.

---

## 7. Technical Risks & Mitigations

| Risk | Severity | Mitigation |
| :--- | :--- | :--- |
| Target Android app sets `allowAudioPlaybackCapture="false"` or plays DRM video | High | Detect zeroed/silent buffer (`allZeros` check across first 2 seconds of playback capture); immediately notify user with clear explanation and offer Microphone fallback mode. |
| Google Play rejection of `SYSTEM_ALERT_WINDOW` / `FOREGROUND_SERVICE_MEDIA_PROJECTION` / `UsageStats` | High | Avoid `AccessibilityService` entirely; provide prominent in-app privacy disclosures before prompts; document Play Console FGS video declaration in `BUILD_ANDROID.md`. |
| iOS Broadcast Extension killed by 50 MB memory watchdog | High | Keep extension pure Swift without Flutter, ML models, or network clients; downsample and write PCM16 directly to fixed 512 KB App Group ring buffer. |
| Duplicate or flickering subtitles across overlapping audio chunks | Medium | Sequence-numbered partial/final state machine (`SubtitleStabilizer`) with fuzzy prefix trim and minimum display cadence. |
| On-device model missing or unsupported on older hardware | Medium | Pre-flight device & OS compatibility check (`DeviceCapabilityService`); clear banner prompting model download or one-tap switch to Cloud AI. |
| User exposes BYOK API key or hits unexpected billing | Medium | Store keys only in Android Keystore / iOS Keychain (`flutter_secure_storage` v10), redact all headers/keys in logger, track session/daily request & estimated audio-minute metrics, and design a clean `ManagedGatewayAdapter` for future server-side key custody + subscriptions. |

---

## 8. Explicitly Deferred / Non-Goals for v1

In strict alignment with OS honesty and scope discipline:
1. **System-wide floating overlay on iOS:** Not permitted by iOS; transparently replaced by PiP captions, Live Activity status/lines, and In-App Live Captioning.
2. **Guaranteed capture from DRM-protected streaming apps** (e.g., Netflix, Widevine/FairPlay streams, or apps opting out of `AudioPlaybackCapture`): Blocked by OS/DRM security; detected and surfaced clearly to the user.
3. **Production Backend Server, User Accounts, Subscriptions & Credit Billing:** Deferred to Phase 2 per architecture plan; v1 implements the extensible `BackendGatewayConfig`, `AuthStrategy`, `EntitlementRepository`, and versioned API client contracts so the backend drops in cleanly later without core refactoring.
4. **SRT Export & Offline Whisper/ONNX large binary bundling inside initial APK/IPA:** Deferred to v1.1/v2 roadmap (`ROADMAP.md`) to keep v1 binary lean and stable, while v1 uses native OS speech + ML Kit on-device models + Cloud providers.
