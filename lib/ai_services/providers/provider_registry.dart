import '../../domain/entities/enums.dart';
import '../../domain/services/ai_contracts.dart';

/// Resolves concrete [SpeechProvider] and [TranslationProvider] adapters by type.
class ProviderRegistry {
  ProviderRegistry({
    required this.geminiSpeech,
    required this.geminiTranslation,
    required this.openAiSpeech,
    required this.openAiTranslation,
    required this.deepgramSpeech,
    required this.customGatewaySpeech,
    required this.customGatewayTranslation,
    required this.onDeviceSpeech,
    required this.mlKitTranslation,
  });

  final SpeechProvider geminiSpeech;
  final TranslationProvider geminiTranslation;
  final SpeechProvider openAiSpeech;
  final TranslationProvider openAiTranslation;
  final SpeechProvider deepgramSpeech;
  final SpeechProvider customGatewaySpeech;
  final TranslationProvider customGatewayTranslation;
  final SpeechProvider onDeviceSpeech;
  final TranslationProvider mlKitTranslation;

  /// Returns the [SpeechProvider] matching [type].
  SpeechProvider speechFor(ProviderType type) {
    return switch (type) {
      ProviderType.gemini => geminiSpeech,
      ProviderType.openAi => openAiSpeech,
      ProviderType.deepgram => deepgramSpeech,
      ProviderType.customGateway => customGatewaySpeech,
      ProviderType.onDeviceNative || ProviderType.mlKitOffline => onDeviceSpeech,
    };
  }

  /// Returns the [TranslationProvider] matching [type].
  TranslationProvider translationFor(ProviderType type) {
    return switch (type) {
      ProviderType.gemini => geminiTranslation,
      ProviderType.openAi => openAiTranslation,
      ProviderType.customGateway => customGatewayTranslation,
      // Deepgram is STT-only; fall back to Gemini when paired.
      ProviderType.deepgram => geminiTranslation,
      ProviderType.mlKitOffline || ProviderType.onDeviceNative => mlKitTranslation,
    };
  }
}
