# Testing & Quality Assurance — Matnbebin

## 1. Automated Test Suites

Run static analysis and all automated tests from the repository root:

```powershell
dart analyze --fatal-infos
flutter test -r expanded
```

### Coverage Map

| Suite | File | Scope Verified |
| :--- | :--- | :--- |
| **Language Detection** | `test/unit/language_detector_test.dart` | Persian vs Arabic distinction, high-confidence ASR hints, Cyrillic/JA/KO/ZH scripts, low-confidence confirmation trigger |
| **Pipeline & Translation** | `test/unit/translation_and_stabilizer_test.dart` | Overlap word trimming, duplicate suppression, context retention, line clamping, uncensored-by-default prompt builder, WAV header encoding, Energy VAD & zeroed DRM detection |
| **Settings & Security** | `test/unit/settings_and_security_test.dart` | Privacy defaults, persistence across restarts, Reset to Defaults, credential redaction in `SecureLogger` |
| **AI Providers & HTTP** | `test/unit/provider_and_network_test.dart` | Non-secret `ProviderConfig` serialization, Gemini `x-goog-api-key` & 401 mapping, OpenAI JSON translation, Deepgram Nova-3 WS parsing, Custom Gateway guardrails |
| **Resource & Error Recovery** | `test/unit/resource_and_error_recovery_test.dart` | Thermal & Battery Saver throttling, all 15 error categories in EN/FA with secret redaction |
| **Session Integration** | `test/integration/subtitle_session_flow_test.dart` | Cloud consent gate, PCM->VAD->STT->Translation->Overlay flow, privacy off transcript guard, permission denial recovery, Play/Pause state preservation, App-Switch `turnOffAll` |
| **UI & Localization** | `test/widget/ui_flows_test.dart` | Home controls, Cloud consent modal, Persian RTL switch, Dark/Light theme switching, 8-step Onboarding with declined permissions |

---

## 2. Physical Device & Platform Verification Matrix

Perform these manual verification passes on real hardware before store submission:

### Android (Physical Device, Android 10–16)
- [ ] Approve `MediaProjection` prompt over YouTube / Reels and verify live bilingual overlay floats and drags cleanly.
- [ ] Lock overlay position and verify drag is disabled until unlocked.
- [ ] Trigger DRM-protected app playback and verify Matnbebin detects silent frames without crashing and recommends Microphone fallback.
- [ ] Pause and resume video; confirm processing pauses and resumes without wiping visible subtitle prematurely.
- [ ] Grant `PACKAGE_USAGE_STATS`, switch apps in Auto-Start mode, and test `Yes`, `No`, and `Turn off completely`.
- [ ] Toggle Airplane Mode mid-session and verify user-friendly offline alert + Retry/Stop recovery.
- [ ] Verify notification Pause/Resume/Stop buttons stop the Foreground Service cleanly.

### iOS (Physical Device, iOS 16.1+ on macOS/Xcode)
- [ ] Start In-App Microphone Captions with `SFSpeechRecognizer` and verify bilingual rendering.
- [ ] Trigger `RPSystemBroadcastPickerView`, select Matnbebin Broadcast Extension, switch apps with Picture-in-Picture active, and verify subtitle frames update in the PiP window.
- [ ] Verify Lock Screen / Dynamic Island Live Activity updates smoothly without hitting system throttling.
- [ ] Verify iOS compatibility screen clearly explains that third-party app overlays are restricted by iOS.
