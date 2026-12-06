import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/services/ai_contracts.dart';
import '../../infrastructure/network/dio_client_factory.dart';
import '../pipeline/wav_encoder.dart';
import 'translation_prompt_builder.dart';

/// OpenAI Speech-to-Text adapter using `/audio/transcriptions` (`gpt-transcribe`).
class OpenAiSpeechProvider implements SpeechProvider {
  OpenAiSpeechProvider({required this.dio, required this.clientFactory});

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.openAi;

  @override
  Future<SpeechRecognitionResult> transcribeChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    _requireKey(apiKeyOrToken);
    final base = _cleanBase(config.endpointUrl);
    final wavBytes = WavEncoder.encodePcm16Mono(
      request.pcm16MonoBytes,
      sampleRateHz: request.sampleRateHz,
    );
    final model = config.speechModel.isNotEmpty
        ? config.speechModel
        : 'gpt-transcribe';

    return clientFactory.executeWithBackoff(() async {
      final form = FormData.fromMap({
        'file': MultipartFile.fromBytes(wavBytes, filename: 'chunk.wav'),
        'model': model,
        if (request.preferredLanguageCode != null &&
            request.preferredLanguageCode != 'auto')
          'language': request.preferredLanguageCode,
        'response_format': 'json',
      });

      final response = await dio.post<Map<String, dynamic>>(
        '$base/audio/transcriptions',
        data: form,
        options: Options(
          headers: {'Authorization': 'Bearer $apiKeyOrToken'},
        ),
      );
      final status = response.statusCode ?? 500;
      if (status < 200 || status >= 300 || response.data == null) {
        throw DioClientFactory.mapHttpStatus(status, response.data);
      }

      final data = response.data!;
      final text = (data['text'] as String? ?? '').trim();
      final lang = (data['language'] as String? ??
              request.preferredLanguageCode ??
              'en')
          .toLowerCase();
      return SpeechRecognitionResult(
        text: text,
        detectedLanguageCode: lang == 'auto' ? 'en' : lang,
        languageConfidence: lang == 'auto' ? 0.65 : 0.90,
        isFinal: true,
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
      _testOpenAiModels(dio, config, apiKeyOrToken);
}

/// OpenAI Chat translation adapter preserving context, idioms, and tone.
class OpenAiTranslationProvider implements TranslationProvider {
  OpenAiTranslationProvider({required this.dio, required this.clientFactory});

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.openAi;

  @override
  Future<TranslationResult> translate(
    TranslationRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    _requireKey(apiKeyOrToken);
    final base = _cleanBase(config.endpointUrl);
    final model = _selectModel(config, request.qualityTier);

    return clientFactory.executeWithBackoff(() async {
      final response = await dio.post<Map<String, dynamic>>(
        '$base/chat/completions',
        data: {
          'model': model,
          'temperature': 0.2,
          'response_format': {'type': 'json_object'},
          'messages': [
            {
              'role': 'system',
              'content': TranslationPromptBuilder.buildSystemPrompt(request),
            },
            {
              'role': 'user',
              'content': TranslationPromptBuilder.buildUserPrompt(request),
            },
          ],
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKeyOrToken',
            'Content-Type': 'application/json',
          },
        ),
      );
      final status = response.statusCode ?? 500;
      if (status < 200 || status >= 300 || response.data == null) {
        throw DioClientFactory.mapHttpStatus(status, response.data);
      }

      final choices = response.data!['choices'] as List<dynamic>?;
      final content = ((choices?.firstOrNull as Map<String, dynamic>?)?['message']
              as Map<String, dynamic>?)?['content'] as String? ??
          '';
      return _parseJsonTranslation(content, request.sourceLanguageCode);
    });
  }

  @override
  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) =>
      _testOpenAiModels(dio, config, apiKeyOrToken);

  String _selectModel(ProviderConfig config, AiQualityTier tier) {
    if (config.translationModel.isNotEmpty) return config.translationModel;
    return switch (tier) {
      AiQualityTier.fast => 'gpt-4.1-nano',
      AiQualityTier.balanced => 'gpt-4.1-mini',
      AiQualityTier.accurate => 'gpt-4.1',
    };
  }
}

void _requireKey(String? key) {
  if (key == null || key.trim().isEmpty) {
    throw const AiProviderException(
      category: MatnbebinErrorCategory.apiAuth,
      message: 'API key is missing for OpenAI.',
    );
  }
}

String _cleanBase(String url) => url.trim().replaceAll(RegExp(r'/$'), '');

Future<ProviderTestResult> _testOpenAiModels(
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
      options: Options(headers: {'Authorization': 'Bearer $apiKey'}),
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

TranslationResult _parseJsonTranslation(String content, String fallbackSource) {
  var clean = content.trim();
  if (clean.startsWith('```')) {
    clean = clean.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
    clean = clean.replaceFirst(RegExp(r'\s*```$'), '').trim();
  }
  try {
    final map = jsonDecode(clean) as Map<String, dynamic>;
    return TranslationResult(
      translatedText: (map['translated_text'] as String? ?? clean).trim(),
      detectedSourceLanguage:
          (map['source_language'] as String? ?? fallbackSource).toLowerCase(),
    );
  } catch (_) {
    return TranslationResult(
      translatedText: clean,
      detectedSourceLanguage: fallbackSource,
    );
  }
}
