# Roadmap — Matnbebin

## Version 1.0 (Current Foundation)

- Cross-platform Flutter architecture (Clean Architecture + Riverpod + GoRouter + Pigeon)
- Bilingual EN (LTR) / FA (RTL) UI across all 15 screens with Dark / Light / Auto themes and Orange Accent identity
- Privacy by Design (explicit Cloud consent, transcript saving OFF by default, Keystore/Keychain vault, secret-redacting logger)
- Cloud AI adapters (Gemini, OpenAI, Deepgram, Custom OpenAI-compatible Gateway) + On-Device OS Speech & Google ML Kit offline translation
- Real Android `MediaProjection` + `AudioPlaybackCapture` Foreground Service & native `WindowManager` overlay
- Honest iOS `ReplayKit` Broadcast Extension, Picture-in-Picture subtitle renderer, Live Activity, and In-App Live Mode

---

## Phase 2 — Managed Backend, Public Key Custody & Subscriptions (Next)

Because Matnbebin's `ProviderAuthMode`, `CustomGateway` adapter (`X-API-Version: 1`), and `EntitlementRepository` are decoupled from the UI and Subtitle Engine, Phase 2 drops in without rewriting core modules:

1. **Managed Backend Gateway (Server-Side):**
   - Modular API service (`/v1/auth`, `/v1/entitlements`, `/v1/audio/transcriptions`, `/v1/chat/completions`)
   - Holds your master/shared AI provider keys safely inside server Secret Manager / KMS (never shipped in mobile binaries)
   - Enforces user authentication, subscription tiers, credit/minute metering, and per-user rate limiting
2. **In-App Accounts & Subscription Plans:**
   - Replace `LocalByokEntitlementRepository` usage path with `RemoteBackendEntitlementRepository`
   - Real-time credit/minute balance synced into **Processing Status**
   - StoreKit 2 (iOS) and Google Play Billing (Android) purchase verification on backend

---

## Phase 3 — Advanced Offline & Productivity Features

- **SRT / VTT Subtitle Export:** Export saved transcript sessions directly from **Transcript History**
- **Bundled Local Streaming ASR (`sherpa-onnx` / `whisper.cpp`):** Optional downloadable on-device streaming speech models for full offline accuracy without relying on OEM speech packs
- **Expanded Language Registry:** One-entry additions to `SupportedLanguages` and ML Kit pack catalog
- **Speaker Diarization Tags:** Visual speaker separation (`[1]`, `[2]`) when supported by streaming providers
