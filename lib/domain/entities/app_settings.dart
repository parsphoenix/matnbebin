import 'package:meta/meta.dart';

import 'enums.dart';
import 'subtitle_models.dart';

/// Persistent application settings stored across restarts.
@immutable
class AppSettings {
  /// Creates an [AppSettings] snapshot.
  const AppSettings({
    required this.onboardingCompleted,
    required this.uiLanguage,
    required this.speechSourceLanguage,
    required this.targetLanguageCode,
    required this.outputMode,
    required this.aiMode,
    required this.qualityTier,
    required this.translationStyle,
    required this.censorProfanity,
    required this.themePreference,
    required this.activationMode,
    required this.audioSourceMode,
    required this.batterySaver,
    required this.warnOnCellular,
    required this.nonEssentialNotifications,
    required this.cloudAudioConsentAccepted,
    required this.transcriptSavingEnabled,
    required this.transcriptSaveMode,
    required this.activeSpeechProvider,
    required this.activeTranslationProvider,
    required this.subtitleStyle,
  });

  /// Returns safe, fast Persian-ready defaults for Matnbebin.
  factory AppSettings.defaults() {
    return AppSettings(
      onboardingCompleted: false,
      uiLanguage: AppLanguage.system,
      speechSourceLanguage: 'fa',
      targetLanguageCode: 'fa',
      outputMode: SubtitleOutputMode.original,
      aiMode: AiProcessingMode.cloud,
      qualityTier: AiQualityTier.fast,
      translationStyle: TranslationStyle.smartNatural,
      censorProfanity: false,
      themePreference: AppThemePreference.dark,
      activationMode: ActivationMode.autoSupportedApps,
      audioSourceMode: AudioSourceMode.systemPlayback,
      batterySaver: false,
      warnOnCellular: true,
      nonEssentialNotifications: true,
      cloudAudioConsentAccepted: false,
      transcriptSavingEnabled: false,
      transcriptSaveMode: TranscriptSaveMode.both,
      activeSpeechProvider: ProviderType.gemini,
      activeTranslationProvider: ProviderType.gemini,
      subtitleStyle: SubtitleStyleConfig.defaults(),
    );
  }

  /// Deserializes settings from JSON.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final defaults = AppSettings.defaults();
    return AppSettings(
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      uiLanguage: AppLanguage.values.firstWhere(
        (e) => e.name == json['uiLanguage'],
        orElse: () => defaults.uiLanguage,
      ),
      speechSourceLanguage:
          json['speechSourceLanguage'] as String? ?? defaults.speechSourceLanguage,
      targetLanguageCode:
          json['targetLanguageCode'] as String? ?? defaults.targetLanguageCode,
      outputMode: SubtitleOutputMode.values.firstWhere(
        (e) => e.name == json['outputMode'],
        orElse: () => defaults.outputMode,
      ),
      aiMode: AiProcessingMode.values.firstWhere(
        (e) => e.name == json['aiMode'],
        orElse: () => defaults.aiMode,
      ),
      qualityTier: AiQualityTier.values.firstWhere(
        (e) => e.name == json['qualityTier'],
        orElse: () => defaults.qualityTier,
      ),
      translationStyle: TranslationStyle.values.firstWhere(
        (e) => e.name == json['translationStyle'],
        orElse: () => defaults.translationStyle,
      ),
      censorProfanity: json['censorProfanity'] as bool? ?? false,
      themePreference: AppThemePreference.values.firstWhere(
        (e) => e.name == json['themePreference'],
        orElse: () => defaults.themePreference,
      ),
      activationMode: ActivationMode.values.firstWhere(
        (e) => e.name == json['activationMode'],
        orElse: () => defaults.activationMode,
      ),
      audioSourceMode: AudioSourceMode.values.firstWhere(
        (e) => e.name == json['audioSourceMode'],
        orElse: () => defaults.audioSourceMode,
      ),
      batterySaver: json['batterySaver'] as bool? ?? false,
      warnOnCellular: json['warnOnCellular'] as bool? ?? true,
      nonEssentialNotifications:
          json['nonEssentialNotifications'] as bool? ?? true,
      cloudAudioConsentAccepted:
          json['cloudAudioConsentAccepted'] as bool? ?? false,
      transcriptSavingEnabled:
          json['transcriptSavingEnabled'] as bool? ?? false,
      transcriptSaveMode: TranscriptSaveMode.values.firstWhere(
        (e) => e.name == json['transcriptSaveMode'],
        orElse: () => defaults.transcriptSaveMode,
      ),
      activeSpeechProvider: ProviderType.values.firstWhere(
        (e) => e.name == json['activeSpeechProvider'],
        orElse: () => defaults.activeSpeechProvider,
      ),
      activeTranslationProvider: ProviderType.values.firstWhere(
        (e) => e.name == json['activeTranslationProvider'],
        orElse: () => defaults.activeTranslationProvider,
      ),
      subtitleStyle: json['subtitleStyle'] is Map<String, dynamic>
          ? SubtitleStyleConfig.fromJson(
              json['subtitleStyle'] as Map<String, dynamic>,
            )
          : defaults.subtitleStyle,
    );
  }

  final bool onboardingCompleted;
  final AppLanguage uiLanguage;
  final String speechSourceLanguage;
  final String targetLanguageCode;
  final SubtitleOutputMode outputMode;
  final AiProcessingMode aiMode;
  final AiQualityTier qualityTier;
  final TranslationStyle translationStyle;
  final bool censorProfanity;
  final AppThemePreference themePreference;
  final ActivationMode activationMode;
  final AudioSourceMode audioSourceMode;
  final bool batterySaver;
  final bool warnOnCellular;
  final bool nonEssentialNotifications;
  final bool cloudAudioConsentAccepted;
  final bool transcriptSavingEnabled;
  final TranscriptSaveMode transcriptSaveMode;
  final ProviderType activeSpeechProvider;
  final ProviderType activeTranslationProvider;
  final SubtitleStyleConfig subtitleStyle;

  /// Returns a modified copy.
  AppSettings copyWith({
    bool? onboardingCompleted,
    AppLanguage? uiLanguage,
    String? speechSourceLanguage,
    String? targetLanguageCode,
    SubtitleOutputMode? outputMode,
    AiProcessingMode? aiMode,
    AiQualityTier? qualityTier,
    TranslationStyle? translationStyle,
    bool? censorProfanity,
    AppThemePreference? themePreference,
    ActivationMode? activationMode,
    AudioSourceMode? audioSourceMode,
    bool? batterySaver,
    bool? warnOnCellular,
    bool? nonEssentialNotifications,
    bool? cloudAudioConsentAccepted,
    bool? transcriptSavingEnabled,
    TranscriptSaveMode? transcriptSaveMode,
    ProviderType? activeSpeechProvider,
    ProviderType? activeTranslationProvider,
    SubtitleStyleConfig? subtitleStyle,
  }) {
    return AppSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      uiLanguage: uiLanguage ?? this.uiLanguage,
      speechSourceLanguage: speechSourceLanguage ?? this.speechSourceLanguage,
      targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
      outputMode: outputMode ?? this.outputMode,
      aiMode: aiMode ?? this.aiMode,
      qualityTier: qualityTier ?? this.qualityTier,
      translationStyle: translationStyle ?? this.translationStyle,
      censorProfanity: censorProfanity ?? this.censorProfanity,
      themePreference: themePreference ?? this.themePreference,
      activationMode: activationMode ?? this.activationMode,
      audioSourceMode: audioSourceMode ?? this.audioSourceMode,
      batterySaver: batterySaver ?? this.batterySaver,
      warnOnCellular: warnOnCellular ?? this.warnOnCellular,
      nonEssentialNotifications:
          nonEssentialNotifications ?? this.nonEssentialNotifications,
      cloudAudioConsentAccepted:
          cloudAudioConsentAccepted ?? this.cloudAudioConsentAccepted,
      transcriptSavingEnabled:
          transcriptSavingEnabled ?? this.transcriptSavingEnabled,
      transcriptSaveMode: transcriptSaveMode ?? this.transcriptSaveMode,
      activeSpeechProvider: activeSpeechProvider ?? this.activeSpeechProvider,
      activeTranslationProvider:
          activeTranslationProvider ?? this.activeTranslationProvider,
      subtitleStyle: subtitleStyle ?? this.subtitleStyle,
    );
  }

  /// Serializes settings to JSON.
  Map<String, dynamic> toJson() {
    return {
      'onboardingCompleted': onboardingCompleted,
      'uiLanguage': uiLanguage.name,
      'speechSourceLanguage': speechSourceLanguage,
      'targetLanguageCode': targetLanguageCode,
      'outputMode': outputMode.name,
      'aiMode': aiMode.name,
      'qualityTier': qualityTier.name,
      'translationStyle': translationStyle.name,
      'censorProfanity': censorProfanity,
      'themePreference': themePreference.name,
      'activationMode': activationMode.name,
      'audioSourceMode': audioSourceMode.name,
      'batterySaver': batterySaver,
      'warnOnCellular': warnOnCellular,
      'nonEssentialNotifications': nonEssentialNotifications,
      'cloudAudioConsentAccepted': cloudAudioConsentAccepted,
      'transcriptSavingEnabled': transcriptSavingEnabled,
      'transcriptSaveMode': transcriptSaveMode.name,
      'activeSpeechProvider': activeSpeechProvider.name,
      'activeTranslationProvider': activeTranslationProvider.name,
      'subtitleStyle': subtitleStyle.toJson(),
    };
  }
}
