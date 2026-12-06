# Architecture — Matnbebin

## 1. Architectural Goals

Matnbebin is engineered with **Clean Architecture**, strict separation of concerns, and **provider/backend independence**:

- **Zero UI blocking:** Audio capture, VAD, speech recognition, translation, database writes, and native IPC all run asynchronously off the UI thread.
- **Pluggable AI & Future Managed Backend:** Switching between BYOK Cloud providers (OpenAI, Gemini, Deepgram, OpenAI-compatible), On-Device engines (OS Speech + ML Kit), and the future **Matnbebin Managed Backend Gateway** (subscription + server-held developer API key) requires zero changes to the subtitle engine or UI.
- **Honest Platform Abstraction:** Android and iOS share a common Dart interface via **Pigeon**, while honoring real platform capabilities (`PlatformCapabilities`) instead of faking unsupported features.
- **Privacy by Design:** Explicit Cloud disclosure & consent before sending audio, transcript history disabled by default, zero API keys in code/logs, and secure Keystore/Keychain storage.

---

## 2. Layered Architecture

```text
+-------------------------------------------------------------------+
|                        Presentation Layer                          |
|  15 Screens (Material 3 Dark/Light/Auto, Orange Accent, RTL/LTR)   |
|  Riverpod Notifiers / ViewModels • GoRouter • AppLocalizations      |
+-------------------------------------------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                        Application Layer                           |
|  SubtitleSessionOrchestrator • ResourcePolicyCoordinator           |
|  AppSwitchHandler • ErrorRecoveryCoordinator • OnboardingFlow      |
+-------------------------------------------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                          Domain Layer                              |
|  Pure Dart Entities & Contracts (no Flutter/HTTP/Native imports)   |
|  SubtitleCue • AudioFrame • SpeechResult • TranslationResult       |
|  SpeechProvider • TranslationProvider • AIModelProvider            |
|  EntitlementRepository • SettingsRepository • TranscriptRepository |
+-------------------------------------------------------------------+
          |                                           |
          v                                           v
+-----------------------------+     +-------------------------------+
|    AI Services Layer        |     |         Data Layer            |
|  • OpenAiSpeech/Translation |     |  • SettingsLocalDataSource    |
|  • GeminiSpeech/Translation |     |  • SecureKeyVault (Keystore/  |
|  • DeepgramSpeechProvider   |     |    Keychain via SecureStorage)|
|  • CustomGatewayAdapter     |     |  • TranscriptSqfliteDb        |
|  • ManagedBackendAdapter*   |     |  • UsageCostTracker           |
|  • OnDeviceSpeechAdapter    |     |  • EntitlementRepository      |
|  • MlKitTranslationAdapter  |     +-------------------------------+
|  • SubtitleStabilizer / VAD |
+-----------------------------+
          |                                           |
          v                                           v
+-------------------------------------------------------------------+
|                   Platform Integration Layer                       |
|  Pigeon Type-Safe Bridge (NativeControlApi / NativeEventsStream)   |
|  • Android (Kotlin): MediaProjection AudioPlaybackCapture FGS,     |
|    Native WindowManager Overlay, UsageStats + MediaSession Monitor |
|  • iOS (Swift): RPBroadcastUploadExtension + AppGroup RingBuffer,  |
|    PipSubtitleController, ActivityKit LiveActivity, AVAudioEngine  |
+-------------------------------------------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|                      Infrastructure Layer                          |
|  Dio HTTP Client (Retry/Backoff/Redacting Logger) • Connectivity   |
|  Battery/Thermal Monitor • Secure Logger • Notification Dispatcher |
+-------------------------------------------------------------------+
```

*\* `ManagedBackendAdapter` & `BackendAuthStrategy` are structurally built in v1 so future subscriptions and server-managed keys connect via `/v1/...` endpoints without refactoring core layers.*

---

## 3. Directory Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart                     # MaterialApp.router, Themes, Localization, RTL/LTR
│   ├── router.dart                  # GoRouter declarative routes for all 15 screens
│   └── providers.dart               # Riverpod dependency graph & service wiring
├── l10n/
│   ├── app_en.arb                   # English UI strings
│   └── app_fa.arb                   # Persian UI strings (full RTL + punctuation/bidi)
├── domain/
│   ├── entities/                    # SubtitleCue, AudioChunk, LanguageInfo, ProviderConfig,
│   │                                # SubtitleStyle, AppSettings, PlatformCapabilities,
│   │                                # SessionStatus, UsageMetrics, SubscriptionEntitlement
│   ├── repositories/                # Abstract interfaces for Settings, Transcripts, Keys,
│   │                                # Providers, Entitlements, Permissions, PlatformBridge
│   └── services/                    # Abstract SpeechProvider, TranslationProvider,
│                                    # LanguageDetector, VadDetector, SubtitleStabilizer
├── application/
│   ├── subtitle_session_controller.dart   # End-to-end live pipeline & pause/resume/switch
│   ├── resource_policy_coordinator.dart   # Silence/Battery/Thermal/Cellular throttling
│   ├── app_switch_coordinator.dart        # Prompts on app switch & handles full shutoff
│   ├── error_recovery_coordinator.dart    # Backoff, deduped retries, user-friendly errors
│   └── compatibility_checker.dart         # Device capability & readiness evaluation
├── ai_services/
│   ├── vad/energy_vad_detector.dart       # Zero-allocation PCM16 RMS + adaptive noise floor
│   ├── pipeline/subtitle_stabilizer.dart  # Partial/final reconciliation & duplicate guard
│   ├── pipeline/wav_encoder.dart          # In-memory PCM16 -> RIFF WAV bytes (no temp files)
│   ├── providers/
│   │   ├── provider_registry.dart         # Factory routing Speech & Translation adapters
│   │   ├── openai_provider.dart           # OpenAI gpt-transcribe + Chat translation
│   │   ├── gemini_provider.dart           # Gemini 3.5/3.8/4 audio & contextual translation
│   │   ├── deepgram_provider.dart         # Deepgram Nova-3 REST/WebSocket STT
│   │   ├── custom_gateway_provider.dart   # OpenAI-compatible & Future Managed Backend API v1
│   │   ├── on_device_speech_provider.dart # Bridges native OS SpeechRecognizer / SFSpeech
│   │   └── mlkit_translation_provider.dart# On-device ML Kit Language ID & Translation
├── data/
│   ├── datasources/
│   │   ├── secure_key_vault.dart          # flutter_secure_storage v10 (Keystore/Keychain)
│   │   ├── settings_storage.dart          # SharedPreferences persistent user config
│   │   └── transcript_database.dart       # sqflite encrypted/local optional history
│   └── repositories/                      # Concrete Repository implementations
├── platform/
│   ├── generated/native_bridge.g.dart     # Pigeon generated Dart API
│   └── native_platform_bridge.dart        # High-level wrapper + EventChannel PCM/events
├── infrastructure/
│   ├── logging/secure_logger.dart         # Redacts API keys, Bearer tokens, auth headers
│   ├── network/dio_client_factory.dart    # Exponential backoff, 429 handling, timeouts
│   └── monitoring/device_resource_monitor.dart # Connectivity, Battery, Thermal sensors
└── ui/
    ├── theme/                             # MatnbebinColors, MatnbebinTheme (Dark/Light/Auto)
    ├── widgets/                           # Shared status badges, cards (2-4px radius), preview
    └── screens/                           # All 15 required screens
```

---

## 4. Core Data Flows

### 4.1 Live Audio -> Subtitle Pipeline
1. **Native Capture** (Android `AudioPlaybackCapture` / `AudioRecord`, or iOS `RPBroadcastUploadExtension` / `AVAudioEngine`) captures 16 kHz, 16-bit mono PCM buffers.
2. **EventChannel Stream** pushes compact raw `Uint8List` PCM chunks asynchronously to Dart (`SubtitleSessionController`).
3. **Energy VAD (`EnergyVadDetector`)** evaluates RMS amplitude against an adaptive noise floor:
   - During **silence** (> 600 ms below threshold): heavy STT/translation requests pause automatically; existing subtitle remains visible until stale timeout or new speech.
   - During **media pause** (detected via `MediaSessionManager` on Android or silence + ReplayKit pause on iOS): processing pauses cleanly without clearing context.
4. **Speech Recognition (`SpeechProvider`)**:
   - Sends chunk/stream to active provider (On-device OS STT, OpenAI `gpt-transcribe`, Gemini `gemini-3.5-transcribe`, Deepgram `nova-3`, or Managed Gateway).
   - Emits `SpeechSegment(text, detectedLanguageCode, languageConfidence, isFinal, sequenceId)`.
5. **Language Confidence Check**:
   - In `Auto Detect` mode, if `languageConfidence < 0.65`, flags `lowConfidenceLanguage` to prompt user to confirm spoken language without halting playback.
6. **Translation Engine (`TranslationProvider`)**:
   - If `outputMode == original` or `detectedLanguage == targetLanguage`, bypasses translation (saving latency, battery, and cost).
   - Otherwise, sends segment + last 2 finalized context utterances + selected style (`Smart Natural`, `Natural`, `Formal`, `Faithful`, `Specialist`) + profanity preference.
7. **Deduplication & Stabilization (`SubtitleStabilizer`)**:
   - Trims overlapping words between adjacent chunks, deduplicates repeated segments, formats 2 or 3 balanced lines (`Bilingual` separates Original & Translated cleanly).
8. **Display Dispatch**:
   - Updates in-app live state + pushes rendered text & style config over Pigeon (`updateOverlaySubtitle`) to Android native `WindowManager` overlay, or iOS PiP `AVSampleBufferDisplayLayer` + Live Activity!

### 4.2 Future Backend & Subscription Extensibility
To support your Phase 2 goal (hosting your shared/public API keys securely on a server with user accounts & paid subscriptions):
1. **`ProviderAuthMode`:** Every provider supports `byokLocalKey`, `managedBackendToken`, or `onDevice`.
2. **`BackendGatewayClient` (`custom_gateway_provider.dart`):** Speaks versioned `/v1/speech/transcribe`, `/v1/translate`, `/v1/entitlements` with `X-API-Version: 1`, `Authorization: Bearer <session_jwt>`, and `429 Retry-After` handling.
3. **`EntitlementRepository`:** Currently uses `LocalByokEntitlementRepository` (explicitly marking quota as `"Local BYOK"` with real local request/minute counters). Swapping to `RemoteBackendEntitlementRepository` populates real remaining credits, plan tier, and server-provisioned model catalogs in `ProcessingStatusScreen` without touching any UI or engine code.

---

## 5. Security & Privacy Architecture

- **No hardcoded secrets:** Zero API keys or server secrets in source, assets, or `.env` bundled into release builds.
- **Secure Storage:** `flutter_secure_storage` `^10.0.0` (RSA OAEP + AES-GCM on Android Keystore API 23+; Keychain `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` on iOS).
- **Redacting Logger:** Every log statement passes through `SecureLogger`, stripping `Authorization`, `x-api-key`, `x-goog-api-key`, `sk-*`, `AIza*`, and JWT tokens.
- **Consent Gate:** Sending audio to any Cloud AI provider is blocked until the user explicitly acknowledges the Cloud Audio Privacy Notice (`cloudAudioConsentAccepted`).
- **Ephemeral by Default:** `transcriptStorageEnabled` defaults to `false`. Audio buffers live strictly in RAM (`Uint8List`) and are never persisted as `.wav` files to disk.
