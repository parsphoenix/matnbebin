/// Supported UI language preferences.
enum AppLanguage {
  /// Follow the operating system locale when supported, otherwise English.
  system,

  /// English (LTR).
  en,

  /// Persian (RTL).
  fa,
}

/// Primary AI inference execution mode.
enum AiProcessingMode {
  /// Remote cloud inference via configured provider or managed backend.
  cloud,

  /// Local on-device inference via OS speech and ML Kit models.
  onDevice,
}

/// Latency vs accuracy quality tier.
enum AiQualityTier {
  /// Minimal chunk window and fastest models.
  fast,

  /// Balanced latency, translation fluency, and API cost (default).
  balanced,

  /// Larger context window and highest accuracy models.
  accurate,
}

/// Translation tone and style presets.
enum TranslationStyle {
  /// Context-aware natural phrasing preserving tone and idioms (default).
  smartNatural,

  /// Smooth conversational phrasing.
  natural,

  /// Polite and formal register.
  formal,

  /// Close literal fidelity to source structure.
  faithful,

  /// Preserves technical terminology and domain jargon.
  specialist,
}

/// Subtitle text layout output mode.
enum SubtitleOutputMode {
  /// Show recognized source speech only.
  original,

  /// Show translated text only.
  translated,

  /// Show original text and translation in two distinct bands.
  bilingual,
}

/// Application visual theme preference.
enum AppThemePreference {
  /// Default dark slate surface with orange accent.
  dark,

  /// Clean light surface with orange accent.
  light,

  /// Follow system dark/light theme.
  auto,
}

/// Subtitle service activation behavior.
enum ActivationMode {
  /// Prompt or start automatically when supported media apps are active.
  autoSupportedApps,

  /// Start only when the user explicitly toggles subtitles on.
  manual,

  /// Completely disabled until user turns it back on.
  completelyOff,
}

/// Screen placement presets for the subtitle container.
enum SubtitlePosition {
  top,
  middle,
  bottom,
  custom,
}

/// What text is persisted when transcript history is enabled.
enum TranscriptSaveMode {
  original,
  translated,
  both,
}

/// Audio capture pipeline source.
enum AudioSourceMode {
  /// Android internal MediaProjection AudioPlaybackCapture.
  systemPlayback,

  /// Hardware microphone / ambient speaker capture.
  microphone,

  /// iOS ReplayKit Broadcast Upload Extension via App Group ring buffer.
  replayKit,
}

/// Live subtitle engine lifecycle states.
enum SubtitleEngineState {
  stopped,
  starting,
  listening,
  processing,
  paused,
  warning,
  error,
}

/// Authentication strategy for AI provider adapters.
enum ProviderAuthMode {
  /// User supplies and stores their own API key in OS Keystore / Keychain.
  byokLocalKey,

  /// Future Phase 2 Matnbebin Managed Backend bearer token & subscription.
  managedBackendToken,

  /// Local on-device models without external credentials.
  onDevice,
}

/// Supported speech and translation backend providers.
enum ProviderType {
  openAi,
  gemini,
  deepgram,
  customGateway,
  onDeviceNative,
  mlKitOffline,
}

/// Device thermal condition levels.
enum ThermalLevel {
  nominal,
  fair,
  serious,
  critical,
}

/// Categorized domain errors for user-friendly recovery.
enum MatnbebinErrorCategory {
  noAudio,
  volumeMuted,
  permissionDenied,
  offline,
  apiAuth,
  apiRateLimit,
  providerError,
  lowLanguageConfidence,
  translationError,
  backgroundStopped,
  unexpectedCrashRecovery,
  overlayRestricted,
  osUnsupported,
  lowMemory,
  thermalThrottle,
  cellularSwitch,
}
