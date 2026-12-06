# API & Provider Setup — Matnbebin

Matnbebin keeps all credentials out of source code and repositories. In v1, users enter their own provider keys (BYOK) which are stored solely inside **Android Keystore** / **iOS Keychain** (`flutter_secure_storage`), or choose **On-Device AI** without external API keys.

---

## 1. Supported Providers in v1

### Google Gemini (Default Cloud Speech + Translation)
- **Endpoints:**
  - HTTP/2 SSE Streaming (`:streamGenerateContent?alt=sse`, default on Android native Foreground Service): `https://generativelanguage.googleapis.com/v1beta`
  - Optional Experimental Live WebSocket: `wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent`
- **Default Models:**
  - Streaming Speech-to-Text (`Fast` / `Balanced` / `Accurate`): `gemini-3.5-flash-lite` (default `MINIMAL` thinking, HTTP/2 SSE + 2-slot overlap) / `gemini-3.5-flash-lite` / `gemini-3.8-flash` (`LOW` thinking)
  - Translation (`Fast` / `Balanced` / `Accurate`): `gemini-3.5-flash-lite` / `gemini-3.5-flash-lite` / `gemini-3.8-flash`
- **Auth Header:** `x-goog-api-key` (never passed in query URLs or logged).

### OpenAI
- **Endpoint:** `https://api.openai.com/v1`
- **Default Models:**
  - Speech-to-Text: `gpt-transcribe` (via `/v1/audio/transcriptions`)
  - Translation: `gpt-4.1-mini` (via `/v1/chat/completions` JSON mode)
- **Auth Header:** `Authorization: Bearer <key>`

### Deepgram Nova-3 (Speech-to-Text)
- **Endpoint:** `https://api.deepgram.com/v1`
- **Model:** `nova-3` (REST `detect_language=true`, WebSocket streaming `language=multi`)
- **Auth Header:** `Authorization: Token <key>`
- **Pairing:** Deepgram handles STT; pair with Gemini, OpenAI, or ML Kit Offline for translation.

### Custom OpenAI-Compatible Gateway (Self-Hosted / Groq / Phase 2 Backend)
- **Endpoint:** User-configured HTTPS base URL (e.g., `https://api.groq.com/openai/v1` or `https://api.yourdomain.com/v1`)
- **Headers:** `Authorization: Bearer <key_or_session_jwt>`, `X-API-Version: 1`

### On-Device Engines (No Cloud API Key Needed)
- **Speech:** `OnDeviceSpeechProvider` bridging Android `SpeechRecognizer` (API 33+ audio pipe / mic) and iOS `SFSpeechRecognizer`.
- **Translation & Language ID:** `MlKitTranslationProvider` (`google_mlkit_translation`) & `HybridLanguageDetector` (`google_mlkit_language_id`). Download offline packs from **AI Settings → Prepare Offline Translation Packs**.

---

## 2. How to Configure in App

1. Open **Settings → AI Provider Management**.
2. Select the provider chip (Gemini, OpenAI, Deepgram, or Custom Gateway).
3. Paste your API key, customize model/endpoint if desired, and tap **Save**.
4. Tap **Test Connection** to verify reachability and measure real latency (`ms`).

---

## 3. Future Managed Backend Contract (Phase 2 Ready)

When you deploy Matnbebin's dedicated Backend to hold your shared/public provider API keys and enforce paid user subscriptions, implement these versioned endpoints under `/v1`:

| Endpoint | Method | Purpose |
| :--- | :--- | :--- |
| `/v1/models` | `GET` | Health & available model catalog check (`Test Connection`). |
| `/v1/audio/transcriptions` | `POST` | Multipart WAV chunk transcription (forwards to server-held provider key). |
| `/v1/chat/completions` | `POST` | Context-aware subtitle translation JSON response. |
| `/v1/entitlements` | `GET` | Returns `{ "planId": "pro", "remainingMinutes": 240.0, "monthlyQuotaMinutes": 300.0, "expiresAt": "..." }`. |

Required Backend safeguards:
- Short-lived user JWT / OAuth verification on every request.
- Per-user & per-IP rate limiting returning standard `429` with `Retry-After`.
- Server-side KMS/Secret Manager custody of your master AI provider keys.
- Structured access logs that strip audio payloads and tokens.
