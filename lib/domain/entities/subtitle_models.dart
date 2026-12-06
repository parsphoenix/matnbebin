import 'package:meta/meta.dart';

import 'enums.dart';

/// Metadata for a supported spoken or target language.
@immutable
class LanguageOption {
  /// Creates a [LanguageOption].
  const LanguageOption({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.isRtl,
    required this.supportsMlKit,
    required this.isCommon,
  });

  /// ISO 639-1 language code.
  final String code;

  /// English display name.
  final String englishName;

  /// Endonym display name.
  final String nativeName;

  /// Whether the language uses right-to-left script.
  final bool isRtl;

  /// Whether Google ML Kit offline translation supports this language.
  final bool supportsMlKit;

  /// Whether this language is prioritized in the v1 quick picker.
  final bool isCommon;
}

/// Extensible registry of supported speech and translation languages.
class SupportedLanguages {
  SupportedLanguages._();

  /// Prioritized languages available in v1.
  static const List<LanguageOption> all = [
    LanguageOption(
      code: 'fa',
      englishName: 'Persian',
      nativeName: 'فارسی',
      isRtl: true,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'en',
      englishName: 'English',
      nativeName: 'English',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'ar',
      englishName: 'Arabic',
      nativeName: 'العربية',
      isRtl: true,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'tr',
      englishName: 'Turkish',
      nativeName: 'Türkçe',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'fr',
      englishName: 'French',
      nativeName: 'Français',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'de',
      englishName: 'German',
      nativeName: 'Deutsch',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'es',
      englishName: 'Spanish',
      nativeName: 'Español',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'ru',
      englishName: 'Russian',
      nativeName: 'Русский',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'ja',
      englishName: 'Japanese',
      nativeName: '日本語',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'ko',
      englishName: 'Korean',
      nativeName: '한국어',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'zh',
      englishName: 'Chinese',
      nativeName: '中文',
      isRtl: false,
      supportsMlKit: true,
      isCommon: true,
    ),
    LanguageOption(
      code: 'hi',
      englishName: 'Hindi',
      nativeName: 'हिन्दी',
      isRtl: false,
      supportsMlKit: true,
      isCommon: false,
    ),
  ];

  /// Looks up a language by ISO code, defaulting to English if unknown.
  static LanguageOption byCode(String code) {
    final normalized = code.split(RegExp('[-_]')).first.toLowerCase();
    for (final lang in all) {
      if (lang.code == normalized) {
        return lang;
      }
    }
    return all[1];
  }
}

/// Visual appearance settings for subtitle rendering.
@immutable
class SubtitleStyleConfig {
  /// Creates a [SubtitleStyleConfig].
  const SubtitleStyleConfig({
    required this.fontSize,
    required this.widthFraction,
    required this.textColorArgb,
    required this.originalTextColorArgb,
    required this.translatedTextColorArgb,
    required this.backgroundColorArgb,
    required this.backgroundOpacity,
    required this.maxLines,
    required this.position,
    required this.customNormalizedX,
    required this.customNormalizedY,
    required this.safeMarginDp,
    required this.positionLocked,
  });

  /// Returns default readable subtitle styling.
  factory SubtitleStyleConfig.defaults() {
    return const SubtitleStyleConfig(
      fontSize: 17.0,
      widthFraction: 0.90,
      textColorArgb: 0xFFFFFFFF,
      originalTextColorArgb: 0xFFB8C2D1,
      translatedTextColorArgb: 0xFFFFFFFF,
      backgroundColorArgb: 0xFF0E1117,
      backgroundOpacity: 0.45,
      maxLines: 2,
      position: SubtitlePosition.bottom,
      customNormalizedX: 0.5,
      customNormalizedY: 0.84,
      safeMarginDp: 16.0,
      positionLocked: false,
    );
  }

  /// Deserializes a [SubtitleStyleConfig] from JSON.
  factory SubtitleStyleConfig.fromJson(Map<String, dynamic> json) {
    final defaults = SubtitleStyleConfig.defaults();
    return SubtitleStyleConfig(
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? defaults.fontSize,
      widthFraction:
          (json['widthFraction'] as num?)?.toDouble() ?? defaults.widthFraction,
      textColorArgb:
          (json['textColorArgb'] as num?)?.toInt() ?? defaults.textColorArgb,
      originalTextColorArgb: (json['originalTextColorArgb'] as num?)?.toInt() ??
          defaults.originalTextColorArgb,
      translatedTextColorArgb:
          (json['translatedTextColorArgb'] as num?)?.toInt() ??
              defaults.translatedTextColorArgb,
      backgroundColorArgb: (json['backgroundColorArgb'] as num?)?.toInt() ??
          defaults.backgroundColorArgb,
      backgroundOpacity: (json['backgroundOpacity'] as num?)?.toDouble() ??
          defaults.backgroundOpacity,
      maxLines: (json['maxLines'] as num?)?.toInt() == 3 ? 3 : 2,
      position: SubtitlePosition.values.firstWhere(
        (e) => e.name == json['position'],
        orElse: () => defaults.position,
      ),
      customNormalizedX: (json['customNormalizedX'] as num?)?.toDouble() ??
          defaults.customNormalizedX,
      customNormalizedY: (json['customNormalizedY'] as num?)?.toDouble() ??
          defaults.customNormalizedY,
      safeMarginDp:
          (json['safeMarginDp'] as num?)?.toDouble() ?? defaults.safeMarginDp,
      positionLocked:
          json['positionLocked'] as bool? ?? defaults.positionLocked,
    );
  }

  final double fontSize;
  final double widthFraction;
  final int textColorArgb;
  final int originalTextColorArgb;
  final int translatedTextColorArgb;
  final int backgroundColorArgb;
  final double backgroundOpacity;
  final int maxLines;
  final SubtitlePosition position;
  final double customNormalizedX;
  final double customNormalizedY;
  final double safeMarginDp;
  final bool positionLocked;

  /// Returns a copy with updated styling fields.
  SubtitleStyleConfig copyWith({
    double? fontSize,
    double? widthFraction,
    int? textColorArgb,
    int? originalTextColorArgb,
    int? translatedTextColorArgb,
    int? backgroundColorArgb,
    double? backgroundOpacity,
    int? maxLines,
    SubtitlePosition? position,
    double? customNormalizedX,
    double? customNormalizedY,
    double? safeMarginDp,
    bool? positionLocked,
  }) {
    return SubtitleStyleConfig(
      fontSize: fontSize ?? this.fontSize,
      widthFraction: widthFraction ?? this.widthFraction,
      textColorArgb: textColorArgb ?? this.textColorArgb,
      originalTextColorArgb:
          originalTextColorArgb ?? this.originalTextColorArgb,
      translatedTextColorArgb:
          translatedTextColorArgb ?? this.translatedTextColorArgb,
      backgroundColorArgb: backgroundColorArgb ?? this.backgroundColorArgb,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      maxLines: maxLines ?? this.maxLines,
      position: position ?? this.position,
      customNormalizedX: customNormalizedX ?? this.customNormalizedX,
      customNormalizedY: customNormalizedY ?? this.customNormalizedY,
      safeMarginDp: safeMarginDp ?? this.safeMarginDp,
      positionLocked: positionLocked ?? this.positionLocked,
    );
  }

  /// Serializes this configuration to JSON.
  Map<String, dynamic> toJson() {
    return {
      'fontSize': fontSize,
      'widthFraction': widthFraction,
      'textColorArgb': textColorArgb,
      'originalTextColorArgb': originalTextColorArgb,
      'translatedTextColorArgb': translatedTextColorArgb,
      'backgroundColorArgb': backgroundColorArgb,
      'backgroundOpacity': backgroundOpacity,
      'maxLines': maxLines,
      'position': position.name,
      'customNormalizedX': customNormalizedX,
      'customNormalizedY': customNormalizedY,
      'safeMarginDp': safeMarginDp,
      'positionLocked': positionLocked,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubtitleStyleConfig &&
          runtimeType == other.runtimeType &&
          fontSize == other.fontSize &&
          widthFraction == other.widthFraction &&
          textColorArgb == other.textColorArgb &&
          originalTextColorArgb == other.originalTextColorArgb &&
          translatedTextColorArgb == other.translatedTextColorArgb &&
          backgroundColorArgb == other.backgroundColorArgb &&
          backgroundOpacity == other.backgroundOpacity &&
          maxLines == other.maxLines &&
          position == other.position &&
          customNormalizedX == other.customNormalizedX &&
          customNormalizedY == other.customNormalizedY &&
          safeMarginDp == other.safeMarginDp &&
          positionLocked == other.positionLocked;

  @override
  int get hashCode => Object.hash(
        fontSize,
        widthFraction,
        textColorArgb,
        originalTextColorArgb,
        translatedTextColorArgb,
        backgroundColorArgb,
        backgroundOpacity,
        maxLines,
        position,
        customNormalizedX,
        customNormalizedY,
        safeMarginDp,
        positionLocked,
      );
}

/// Real-time subtitle item displayed on screen and overlay.
@immutable
class SubtitleCue {
  /// Creates a [SubtitleCue].
  const SubtitleCue({
    required this.sequenceId,
    required this.originalText,
    required this.translatedText,
    required this.detectedLanguageCode,
    required this.languageConfidence,
    required this.targetLanguageCode,
    required this.isFinal,
    required this.isPaused,
    required this.timestamp,
  });

  final int sequenceId;
  final String originalText;
  final String translatedText;
  final String detectedLanguageCode;
  final double languageConfidence;
  final String targetLanguageCode;
  final bool isFinal;
  final bool isPaused;
  final DateTime timestamp;

  /// Returns a paused copy preserving visible subtitle text.
  SubtitleCue copyWith({
    int? sequenceId,
    String? originalText,
    String? translatedText,
    String? detectedLanguageCode,
    double? languageConfidence,
    String? targetLanguageCode,
    bool? isFinal,
    bool? isPaused,
    DateTime? timestamp,
  }) {
    return SubtitleCue(
      sequenceId: sequenceId ?? this.sequenceId,
      originalText: originalText ?? this.originalText,
      translatedText: translatedText ?? this.translatedText,
      detectedLanguageCode: detectedLanguageCode ?? this.detectedLanguageCode,
      languageConfidence: languageConfidence ?? this.languageConfidence,
      targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
      isFinal: isFinal ?? this.isFinal,
      isPaused: isPaused ?? this.isPaused,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

/// Persisted subtitle transcript record when history saving is enabled.
@immutable
class TranscriptEntry {
  /// Creates a [TranscriptEntry].
  const TranscriptEntry({
    this.id,
    required this.sessionId,
    required this.originalText,
    required this.translatedText,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
    required this.providerName,
    required this.createdAt,
  });

  /// Constructs from SQLite row map.
  factory TranscriptEntry.fromMap(Map<String, dynamic> map) {
    return TranscriptEntry(
      id: map['id'] as int?,
      sessionId: map['session_id'] as String? ?? '',
      originalText: map['original_text'] as String? ?? '',
      translatedText: map['translated_text'] as String? ?? '',
      sourceLanguageCode: map['source_language'] as String? ?? 'auto',
      targetLanguageCode: map['target_language'] as String? ?? 'fa',
      providerName: map['provider_name'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at_ms'] as int?) ?? 0,
      ),
    );
  }

  final int? id;
  final String sessionId;
  final String originalText;
  final String translatedText;
  final String sourceLanguageCode;
  final String targetLanguageCode;
  final String providerName;
  final DateTime createdAt;

  /// Converts to SQLite column map.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'session_id': sessionId,
      'original_text': originalText,
      'translated_text': translatedText,
      'source_language': sourceLanguageCode,
      'target_language': targetLanguageCode,
      'provider_name': providerName,
      'created_at_ms': createdAt.millisecondsSinceEpoch,
    };
  }
}
