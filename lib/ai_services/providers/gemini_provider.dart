import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../domain/services/ai_contracts.dart';
import '../../infrastructure/network/dio_client_factory.dart';
import '../pipeline/wav_encoder.dart';
import 'translation_prompt_builder.dart';

/// Combined audio transcription + translation response for single-hop latency.
class CombinedSpeechTranslationResult {
  const CombinedSpeechTranslationResult({
    required this.originalText,
    required this.translatedText,
    required this.detectedLanguageCode,
    required this.languageConfidence,
    required this.audioDurationSeconds,
    required this.sequenceId,
  });

  final String originalText;
  final String translatedText;
  final String detectedLanguageCode;
  final double languageConfidence;
  final double audioDurationSeconds;
  final int sequenceId;
}

/// Google Gemini multimodal audio transcription, language ID, and single-hop
/// speech-to-translation adapter.
class GeminiSpeechProvider implements SpeechProvider {
  GeminiSpeechProvider({required this.dio, required this.clientFactory});

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.gemini;

  @override
  Future<SpeechRecognitionResult> transcribeChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    _requireKey(apiKeyOrToken);
    final base = _cleanBase(config.endpointUrl);
    final model = _selectSpeechModel(config, request.qualityTier);
    final wavBytes = WavEncoder.encodePcm16Mono(
      request.pcm16MonoBytes,
      sampleRateHz: request.sampleRateHz,
    );
    final base64Audio = base64Encode(wavBytes);
    final isPersianHint = request.preferredLanguageCode?.toLowerCase() == 'fa';
    final langHint = isPersianHint
        ? 'Spoken language is Persian (fa). Write clean natural Persian script with proper half-spaces (ZWNJ).'
        : ((request.preferredLanguageCode != null &&
                request.preferredLanguageCode != 'auto')
            ? 'Hint language: ${request.preferredLanguageCode}.'
            : 'Auto-detect spoken language.');

    return clientFactory.executeWithBackoff(() async {
      final response = await dio.post<Map<String, dynamic>>(
        '$base/models/$model:generateContent',
        data: {
          'contents': [
            {
              'parts': [
                {
                  'text':
                      'Transcribe speech verbatim in original language without translating or censoring. $langHint JSON only: {"text":"...","language_code":"${isPersianHint ? "fa" : "en"}","confidence":0.95}. If no speech: {"text":"","language_code":"und","confidence":0.0}.',
                },
                {
                  'inlineData': {
                    'mimeType': 'audio/wav',
                    'data': base64Audio,
                  },
                },
              ],
            },
          ],
          'generationConfig': _buildGenerationConfig(
            model: model,
            baseEndpoint: base,
            temperature: 0.0,
          ),
        },
        options: Options(
          headers: {
            'x-goog-api-key': apiKeyOrToken,
            'Content-Type': 'application/json',
          },
        ),
      );
      final status = response.statusCode ?? 500;
      if (status < 200 || status >= 300 || response.data == null) {
        throw DioClientFactory.mapHttpStatus(status, response.data);
      }

      final textOut = _extractCandidateText(response.data!);
      final parsed = _parseSpeechJson(
        textOut,
        fallbackLang: request.preferredLanguageCode ?? 'en',
      );
      return SpeechRecognitionResult(
        text: parsed.text,
        detectedLanguageCode: parsed.lang,
        languageConfidence: parsed.confidence,
        isFinal: true,
        audioDurationSeconds: WavEncoder.durationSeconds(
          request.pcm16MonoBytes.length,
          sampleRateHz: request.sampleRateHz,
        ),
        sequenceId: request.sequenceId,
      );
    });
  }

  /// Performs STT and contextual translation in ONE HTTP round-trip, reducing
  /// latency and failure rates on weak or high-ping connections.
  Future<CombinedSpeechTranslationResult> transcribeAndTranslateChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    required String? apiKeyOrToken,
    required String targetLanguageCode,
    required TranslationStyle style,
    required bool censorProfanity,
    List<String> recentContext = const [],
  }) async {
    _requireKey(apiKeyOrToken);
    final base = _cleanBase(config.endpointUrl);
    final model = _selectSpeechModel(config, request.qualityTier);
    final wavBytes = WavEncoder.encodePcm16Mono(
      request.pcm16MonoBytes,
      sampleRateHz: request.sampleRateHz,
    );
    final base64Audio = base64Encode(wavBytes);
    final target = SupportedLanguages.byCode(targetLanguageCode);

    final langHint = (request.preferredLanguageCode != null &&
            request.preferredLanguageCode != 'auto')
        ? 'Spoken language hint: ${request.preferredLanguageCode}.'
        : 'Auto-detect spoken language.';
    final contextNote = recentContext.isEmpty
        ? ''
        : 'Recent preceding lines for context (do not repeat): ${recentContext.join(' | ')}';
    final profanityRule = censorProfanity
        ? 'Replace explicit profanity softly.'
        : 'Do NOT censor profanity; translate faithfully.';

    return clientFactory.executeWithBackoff(() async {
      final response = await dio.post<Map<String, dynamic>>(
        '$base/models/$model:generateContent',
        data: {
          'contents': [
            {
              'parts': [
                {
                  'text':
                      'Verbatim speech transcription + natural ${target.englishName} (${target.code}) subtitle translation ($langHint Style: ${style.name}. $profanityRule $contextNote). JSON only: {"original_text":"...","translated_text":"...","language_code":"en","confidence":0.92}. If no intelligible speech: {"original_text":"","translated_text":"","language_code":"und","confidence":0.0}.',
                },
                {
                  'inlineData': {
                    'mimeType': 'audio/wav',
                    'data': base64Audio,
                  },
                },
              ],
            },
          ],
          'generationConfig': _buildGenerationConfig(
            model: model,
            baseEndpoint: base,
            temperature: 0.1,
          ),
        },
        options: Options(
          headers: {
            'x-goog-api-key': apiKeyOrToken,
            'Content-Type': 'application/json',
          },
        ),
      );

      final status = response.statusCode ?? 500;
      if (status < 200 || status >= 300 || response.data == null) {
        throw DioClientFactory.mapHttpStatus(status, response.data);
      }

      final raw = _stripJsonFences(_extractCandidateText(response.data!));
      final fallbackLang = request.preferredLanguageCode ?? 'en';
      var orig = '';
      var trans = '';
      var lang = fallbackLang;
      var conf = 0.85;

      try {
        final jsonSlice = _extractJsonObject(raw) ?? raw;
        final map = jsonDecode(jsonSlice) as Map<String, dynamic>;
        orig = (map['original_text'] as String? ?? '').trim();
        trans = (map['translated_text'] as String? ?? '').trim();
        final rawLang = (map['language_code'] as String? ?? fallbackLang)
            .toLowerCase()
            .trim();
        lang = (rawLang == 'und' || rawLang == 'auto' || rawLang.isEmpty)
            ? fallbackLang
            : rawLang;
        conf = ((map['confidence'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0);
      } catch (_) {
        // Never leak malformed partial/thought fragments as fake subtitles.
        orig = '';
        trans = '';
      }

      return CombinedSpeechTranslationResult(
        originalText: orig,
        translatedText: trans.isEmpty ? orig : trans,
        detectedLanguageCode: lang,
        languageConfidence: conf,
        audioDurationSeconds: WavEncoder.durationSeconds(
          request.pcm16MonoBytes.length,
          sampleRateHz: request.sampleRateHz,
        ),
        sequenceId: request.sequenceId,
      );
    });
  }

  @override
  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) =>
      _testGeminiModels(dio, config, apiKeyOrToken);

  String _selectSpeechModel(ProviderConfig config, AiQualityTier tier) {
    final configured = config.speechModel.trim();
    if (configured == 'gemini-3.8-flash' && tier == AiQualityTier.fast) {
      return 'gemini-3.5-flash-lite';
    }
    if (configured.isNotEmpty &&
        configured != 'gemini-3.5-transcribe' &&
        configured != 'gemini-3.5-transcribe-live') {
      return configured;
    }
    return switch (tier) {
      AiQualityTier.fast || AiQualityTier.balanced => 'gemini-3.5-flash-lite',
      AiQualityTier.accurate => 'gemini-3.8-flash',
    };
  }
}

/// Google Gemini contextual translation adapter.
class GeminiTranslationProvider implements TranslationProvider {
  GeminiTranslationProvider({required this.dio, required this.clientFactory});

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.gemini;

  @override
  Future<TranslationResult> translate(
    TranslationRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    _requireKey(apiKeyOrToken);
    final base = _cleanBase(config.endpointUrl);
    final model = _selectTranslationModel(config, request.qualityTier);

    return clientFactory.executeWithBackoff(() async {
      final response = await dio.post<Map<String, dynamic>>(
        '$base/models/$model:generateContent',
        data: {
          'systemInstruction': {
            'parts': [
              {'text': TranslationPromptBuilder.buildSystemPrompt(request)},
            ],
          },
          'contents': [
            {
              'parts': [
                {'text': TranslationPromptBuilder.buildUserPrompt(request)},
              ],
            },
          ],
          'generationConfig': _buildGenerationConfig(
            model: model,
            baseEndpoint: base,
            temperature: 0.2,
          ),
        },
        options: Options(
          headers: {
            'x-goog-api-key': apiKeyOrToken,
            'Content-Type': 'application/json',
          },
        ),
      );
      final status = response.statusCode ?? 500;
      if (status < 200 || status >= 300 || response.data == null) {
        throw DioClientFactory.mapHttpStatus(status, response.data);
      }

      final textOut = _stripJsonFences(_extractCandidateText(response.data!));
      try {
        final jsonSlice = _extractJsonObject(textOut) ?? textOut;
        final json = jsonDecode(jsonSlice) as Map<String, dynamic>;
        return TranslationResult(
          translatedText: (json['translated_text'] as String? ?? textOut).trim(),
          detectedSourceLanguage: (json['source_language'] as String? ??
                  request.sourceLanguageCode)
              .toLowerCase(),
        );
      } catch (_) {
        return TranslationResult(
          translatedText: textOut.trim(),
          detectedSourceLanguage: request.sourceLanguageCode,
        );
      }
    });
  }

  @override
  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) =>
      _testGeminiModels(dio, config, apiKeyOrToken);

  String _selectTranslationModel(ProviderConfig config, AiQualityTier tier) {
    final configured = config.translationModel.trim();
    if (configured.isNotEmpty) return configured;
    return switch (tier) {
      AiQualityTier.fast || AiQualityTier.balanced => 'gemini-3.5-flash-lite',
      AiQualityTier.accurate => 'gemini-3.8-flash',
    };
  }
}

Map<String, dynamic> _buildGenerationConfig({
  required String model,
  required String baseEndpoint,
  double? temperature,
}) {
  final isLite = model.contains('lite');
  final cfg = <String, dynamic>{
    'responseMimeType': 'application/json',
    if (!isLite && temperature != null) 'temperature': temperature,
  };
  if (!isLite &&
      baseEndpoint.contains('generativelanguage.googleapis.com') &&
      model.startsWith('gemini-3')) {
    cfg['thinkingConfig'] = {
      'thinkingLevel': 'LOW',
    };
  }
  return cfg;
}

void _requireKey(String? key) {
  if (key == null || key.trim().isEmpty) {
    throw const AiProviderException(
      category: MatnbebinErrorCategory.apiAuth,
      message: 'API key is missing for Gemini.',
    );
  }
}

String _cleanBase(String url) => url.trim().replaceAll(RegExp(r'/$'), '');

String _stripJsonFences(String raw) {
  var s = raw.trim();
  if (s.startsWith('```')) {
    s = s.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
    s = s.replaceFirst(RegExp(r'\s*```$'), '');
  }
  return s.trim();
}

String? _extractJsonObject(String raw) {
  final match = RegExp(r'\{[\s\S]*\}').firstMatch(raw);
  return match?.group(0);
}

String _extractCandidateText(Map<String, dynamic> data) {
  final candidates = data['candidates'] as List<dynamic>?;
  if (candidates == null || candidates.isEmpty) return '';
  final content =
      (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>?;
  final parts = content?['parts'] as List<dynamic>?;
  if (parts == null || parts.isEmpty) return '';
  // Skip thinking parts (`thought: true`) so hidden reasoning never pollutes subtitles.
  final buffer = StringBuffer();
  for (final rawPart in parts) {
    if (rawPart is! Map<String, dynamic>) continue;
    if (rawPart['thought'] == true) continue;
    final audioTx = rawPart['audioTranscription'];
    if (audioTx is Map<String, dynamic>) {
      final txText = audioTx['text'] as String?;
      if (txText != null && txText.isNotEmpty) {
        buffer.write(txText);
        continue;
      }
    }
    final txt = rawPart['text'] as String?;
    if (txt != null && txt.isNotEmpty) {
      buffer.write(txt);
    }
  }
  return buffer.toString().trim();
}

({String text, String lang, double confidence}) _parseSpeechJson(
  String raw, {
  required String fallbackLang,
}) {
  final clean = _stripJsonFences(raw);
  try {
    final jsonSlice = _extractJsonObject(clean) ?? clean;
    final map = jsonDecode(jsonSlice) as Map<String, dynamic>;
    final text = (map['text'] as String? ?? '').trim();
    final lang = (map['language_code'] as String? ?? fallbackLang).toLowerCase();
    final conf = (map['confidence'] as num?)?.toDouble() ?? 0.85;
    return (
      text: text,
      lang: lang == 'und' || lang == 'auto' ? fallbackLang : lang,
      confidence: conf.clamp(0.0, 1.0),
    );
  } catch (_) {
    return (
      text: clean,
      lang: fallbackLang == 'auto' ? 'en' : fallbackLang,
      confidence: 0.60,
    );
  }
}

Future<ProviderTestResult> _testGeminiModels(
  Dio dio,
  ProviderConfig config,
  String? apiKey,
) async {
  if (apiKey == null || apiKey.trim().isEmpty) {
    return const ProviderTestResult(
      success: false,
      latencyMs: 0,
      errorMessage: 'API key is empty.',
    );
  }
  final sw = Stopwatch()..start();
  try {
    final base = _cleanBase(config.endpointUrl);
    final res = await dio.get<dynamic>(
      '$base/models',
      options: Options(headers: {'x-goog-api-key': apiKey}),
    );
    sw.stop();
    final code = res.statusCode ?? 500;
    if (code >= 200 && code < 300) {
      return ProviderTestResult(
        success: true,
        latencyMs: sw.elapsedMilliseconds,
        statusCode: code,
      );
    }
    return ProviderTestResult(
      success: false,
      latencyMs: sw.elapsedMilliseconds,
      statusCode: code,
      errorMessage: 'HTTP $code',
    );
  } on DioException catch (e) {
    sw.stop();
    return ProviderTestResult(
      success: false,
      latencyMs: sw.elapsedMilliseconds,
      statusCode: e.response?.statusCode,
      errorMessage: e.type.name,
    );
  }
}
