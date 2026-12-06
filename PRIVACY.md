# Privacy Policy & Data Handling — Matnbebin

**Effective Baseline:** Version 1.0  
**Core Principle:** Privacy by Design

---

## 1. What Data Matnbebin Receives

- **Audio Buffers (Transient):** During an active subtitle session, Matnbebin receives 16 kHz mono PCM16 audio segments from either Android `AudioPlaybackCapture` / Microphone or iOS `AVAudioEngine` / `ReplayKit` Broadcast Extension.
- **Voice Activity Filtering:** Energy-based Voice Activity Detection (VAD) runs locally in RAM so silent segments are discarded before any network transmission.
- **Device Telemetry:** Connectivity type (Wi-Fi vs Cellular), thermal state, and battery saver state are read solely on-device to adjust processing pace and notify you of mobile data use.
- **App-Switch Identifiers (Android, Optional):** Only if you explicitly enable Usage Access and Auto-Start mode, Matnbebin checks the foreground package name locally to ask whether you want subtitles in the newly opened app. This is never sent externally.

---

## 2. What Data Is Stored on Device

- **Preferences:** UI language, theme, target language, quality tier, translation style, subtitle appearance, and privacy toggles in `SharedPreferences`.
- **Credentials:** User-provided API keys and future session tokens are stored strictly in encrypted OS vaults (**Android Keystore** / **iOS Keychain** via `flutter_secure_storage`).
- **Transcript History (OFF by Default):** `transcriptSavingEnabled` defaults to `false`. Nothing spoken or translated is written to disk unless you opt in under **Privacy Settings**, where you can choose Original only, Translated only, or Both.
- **Audio Files:** **Never written to disk.** Audio buffers reside exclusively in RAM (`Uint8List`) and are overwritten immediately after chunk inference.

---

## 3. What Data Is Sent to Cloud AI Providers

- **Explicit Consent Required:** Before any audio leaves the device in Cloud mode, Matnbebin presents an explicit disclosure modal identifying the active Cloud provider. You may decline and switch to On-Device mode at any time.
- **Cloud Speech Mode:** Only active speech chunks (in-memory WAV bytes) are sent over HTTPS directly to your selected provider (Google Gemini, OpenAI, Deepgram, or your configured Gateway).
- **Cloud Translation Mode:** Transcribed text and the last 2–4 context lines (no device IDs, no app names, no personal identifiers) are transmitted over HTTPS to produce contextual subtitles.
- **On-Device Mode:** No audio or subtitle text is transmitted to external AI servers (ML Kit offline language packs download from Google Play / ML Kit CDN only when requested).

---

## 4. Retention & Deletion

- **In-Memory Audio & Logs:** Audio chunks are garbage-collected right after each API call. Diagnostic logs live in a bounded 120-entry RAM buffer with automatic secret redaction (`Bearer`, `sk-`, `AIza`, `Token`) and clear on app exit or via **Clear Temporary Data**.
- **Saved Transcripts (If Enabled):** Stored locally in `matnbebin_transcripts.db` until you delete individual entries or tap **Delete Saved History** in **Privacy Settings** or **Transcript History**.
- **API Keys:** Deleted immediately from Android Keystore / iOS Keychain when you tap **Remove Key** in **AI Provider Management** or uninstall the app.
