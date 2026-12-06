import 'dart:typed_data';

import '../entities/enums.dart';
import '../entities/provider_models.dart';

/// Input audio payload passed to a [SpeechProvider].
class SpeechRecognitionRequest {
  const SpeechRecognitionRequest({
    required this.pcm16MonoBytes,
    required this.sampleRateHz,
    required this.sequenceId,
    required this.qualityTier,
    this.preferredLanguageCode,
    this.allowAutoDetect = true,
  });

  final Uint8List pcm16MonoBytes;
  final int sampleRateHz;
  final int sequenceId;
  final AiQualityTier qualityTier;
  final String? preferredLanguageCode;
  final bool allowAutoDetect;
}

/// Output segment emitted by a [SpeechProvider].
class SpeechRecognitionResult {
  const SpeechRecognitionResult({
    required this.text,
    required this.detectedLanguageCode,
    required this.languageConfidence,
    required this.isFinal,
    required this.audioDurationSeconds,
    required this.sequenceId,
  });

  final String text;
  final String detectedLanguageCode;
  final double languageConfidence;
  final bool isFinal;
  final double audioDurationSeconds;
  final int sequenceId;
}

/// Provider-agnostic contract for speech recognition engines.
abstract class SpeechProvider {
  ProviderType get type;

  Future<SpeechRecognitionResult> transcribeChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  });

  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  });
}

/// Context-aware translation input payload.
class TranslationRequest {
  const TranslationRequest({
    required this.text,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
    required this.style,
    required this.censorProfanity,
    required this.qualityTier,
    this.recentContext = const [],
  });

  final String text;
  final String sourceLanguageCode;
  final String targetLanguageCode;
  final TranslationStyle style;
  final bool censorProfanity;
  final AiQualityTier qualityTier;
  final List<String> recentContext;
}

/// Output from a [TranslationProvider].
class TranslationResult {
  const TranslationResult({
    required this.translatedText,
    required this.detectedSourceLanguage,
  });

  final String translatedText;
  final String detectedSourceLanguage;
}

/// Provider-agnostic contract for real-time contextual translation.
abstract class TranslationProvider {
  ProviderType get type;

  Future<TranslationResult> translate(
    TranslationRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  });

  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  });
}

/// Language identification outcome combining ASR + text verification.
class LanguageDetectionOutcome {
  const LanguageDetectionOutcome({
    required this.languageCode,
    required this.confidence,
    required this.needsUserConfirmation,
  });

  final String languageCode;
  final double confidence;
  final bool needsUserConfirmation;
}

/// Contract for detecting spoken/transcribed language reliably.
abstract class LanguageDetector {
  Future<LanguageDetectionOutcome> detectLanguage(
    String text, {
    String? asrLanguageHint,
    double? asrConfidence,
  });
}

/// Voice Activity Detection evaluation for an audio chunk.
class VadDecision {
  const VadDecision({
    required this.hasSpeech,
    required this.rmsEnergy,
    required this.noiseFloor,
    required this.isAllZeroSilence,
  });

  final bool hasSpeech;
  final double rmsEnergy;
  final double noiseFloor;
  final bool isAllZeroSilence;
}

/// Exception raised when an AI provider call fails with structured metadata.
class AiProviderException implements Exception {
  const AiProviderException({
    required this.category,
    required this.message,
    this.statusCode,
    this.retryAfterSeconds,
  });

  final MatnbebinErrorCategory category;
  final String message;
  final int? statusCode;
  final int? retryAfterSeconds;

  @override
  String toString() =>
      'AiProviderException(${category.name}, status=$statusCode): $message';
}
