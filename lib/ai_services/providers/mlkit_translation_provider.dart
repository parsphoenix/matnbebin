import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/services/ai_contracts.dart';

/// On-device offline neural translation powered by Google ML Kit.
class MlKitTranslationProvider implements TranslationProvider {
  MlKitTranslationProvider({OnDeviceTranslatorModelManager? modelManager})
      : _modelManager = modelManager ?? OnDeviceTranslatorModelManager();

  final OnDeviceTranslatorModelManager _modelManager;
  final Map<String, OnDeviceTranslator> _cache = {};

  @override
  ProviderType get type => ProviderType.mlKitOffline;

  /// Maps Matnbebin ISO-639-1 codes to ML Kit [TranslateLanguage].
  static TranslateLanguage? mapLanguage(String isoCode) {
    final normalized = isoCode.split(RegExp('[-_]')).first.toLowerCase();
    return switch (normalized) {
      'en' => TranslateLanguage.english,
      'fa' => TranslateLanguage.persian,
      'ar' => TranslateLanguage.arabic,
      'tr' => TranslateLanguage.turkish,
      'fr' => TranslateLanguage.french,
      'de' => TranslateLanguage.german,
      'es' => TranslateLanguage.spanish,
      'ru' => TranslateLanguage.russian,
      'ja' => TranslateLanguage.japanese,
      'ko' => TranslateLanguage.korean,
      'zh' => TranslateLanguage.chinese,
      'hi' => TranslateLanguage.hindi,
      _ => null,
    };
  }

  /// Ensures source and target ML Kit translation models are downloaded locally.
  Future<void> ensureModelsDownloaded({
    required String sourceCode,
    required String targetCode,
  }) async {
    final src = mapLanguage(sourceCode);
    final tgt = mapLanguage(targetCode);
    if (src == null || tgt == null) {
      throw AiProviderException(
        category: MatnbebinErrorCategory.translationError,
        message: 'Offline ML Kit does not support $sourceCode -> $targetCode.',
      );
    }

    if (!await _modelManager.isModelDownloaded(src.bcpCode)) {
      final ok = await _modelManager.downloadModel(src.bcpCode);
      if (!ok) {
        throw AiProviderException(
          category: MatnbebinErrorCategory.offline,
          message: 'Failed to download offline language pack (${src.bcpCode}).',
        );
      }
    }
    if (!await _modelManager.isModelDownloaded(tgt.bcpCode)) {
      final ok = await _modelManager.downloadModel(tgt.bcpCode);
      if (!ok) {
        throw AiProviderException(
          category: MatnbebinErrorCategory.offline,
          message: 'Failed to download offline language pack (${tgt.bcpCode}).',
        );
      }
    }
  }

  @override
  Future<TranslationResult> translate(
    TranslationRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    final srcCode =
        request.sourceLanguageCode == 'auto' ? 'en' : request.sourceLanguageCode;
    final src = mapLanguage(srcCode);
    final tgt = mapLanguage(request.targetLanguageCode);
    if (src == null || tgt == null) {
      throw AiProviderException(
        category: MatnbebinErrorCategory.translationError,
        message:
            'Offline ML Kit translation unavailable for $srcCode -> ${request.targetLanguageCode}.',
      );
    }

    final srcDownloaded = await _modelManager.isModelDownloaded(src.bcpCode);
    final tgtDownloaded = await _modelManager.isModelDownloaded(tgt.bcpCode);
    if (!srcDownloaded || !tgtDownloaded) {
      throw AiProviderException(
        category: MatnbebinErrorCategory.offline,
        message:
            'Offline ML Kit models for ${src.bcpCode}/${tgt.bcpCode} are not downloaded yet.',
      );
    }

    final key = '${src.bcpCode}->${tgt.bcpCode}';
    final translator = _cache.putIfAbsent(
      key,
      () => OnDeviceTranslator(sourceLanguage: src, targetLanguage: tgt),
    );
    final translated = await translator.translateText(request.text);
    return TranslationResult(
      translatedText: translated.trim(),
      detectedSourceLanguage: srcCode,
    );
  }

  @override
  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    final sw = Stopwatch()..start();
    try {
      final enReady = await _modelManager
          .isModelDownloaded(TranslateLanguage.english.bcpCode);
      final faReady = await _modelManager
          .isModelDownloaded(TranslateLanguage.persian.bcpCode);
      sw.stop();
      if (enReady && faReady) {
        return ProviderTestResult(
          success: true,
          latencyMs: sw.elapsedMilliseconds,
        );
      }
      return ProviderTestResult(
        success: false,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: 'Download offline EN/FA packs in AI Settings first.',
      );
    } catch (e) {
      sw.stop();
      return ProviderTestResult(
        success: false,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> dispose() async {
    for (final translator in _cache.values) {
      await translator.close();
    }
    _cache.clear();
  }
}
