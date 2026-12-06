import 'dart:convert';

import 'package:dio/dio.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/services/ai_contracts.dart';
import '../../infrastructure/network/dio_client_factory.dart';
import '../pipeline/wav_encoder.dart';
import 'translation_prompt_builder.dart';

/// Adapter for OpenAI-compatible gateways and the Phase 2 Matnbebin Backend.
///
/// Sends versioned requests (`X-API-Version: 1`) so future server-hosted API
/// keys and subscription enforcement slot in without altering core logic.
class CustomGatewaySpeechProvider implements SpeechProvider {
  CustomGatewaySpeechProvider({required this.dio, required this.clientFactory});

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.customGateway;

  @override
  Future<SpeechRecognitionResult> transcribeChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    _validateGateway(config, apiKeyOrToken);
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
      });

      final response = await dio.post<Map<String, dynamic>>(
        '$base/audio/transcriptions',
        data: form,
        options: Options(
          headers: {
            if (apiKeyOrToken != null && apiKeyOrToken.isNotEmpty)
              'Authorization': 'Bearer $apiKeyOrToken',
            'X-API-Version': '1',
          },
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
        languageConfidence:
            (data['confidence'] as num?)?.toDouble() ?? 0.85,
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
      _testGateway(dio, config, apiKeyOrToken);
}

/// Translation adapter for OpenAI-compatible / Managed Backend endpoints.
class CustomGatewayTranslationProvider implements TranslationProvider {
  CustomGatewayTranslationProvider({
    required this.dio,
    required this.clientFactory,
  });

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.customGateway;

  @override
  Future<TranslationResult> translate(
    TranslationRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    _validateGateway(config, apiKeyOrToken);
    final base = _cleanBase(config.endpointUrl);
    final model = config.translationModel.isNotEmpty
        ? config.translationModel
        : 'gemini-3.8-flash';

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
            if (apiKeyOrToken != null && apiKeyOrToken.isNotEmpty)
              'Authorization': 'Bearer $apiKeyOrToken',
            'X-API-Version': '1',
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
      try {
        final map = jsonDecode(content) as Map<String, dynamic>;
        return TranslationResult(
          translatedText: (map['translated_text'] as String? ?? content).trim(),
          detectedSourceLanguage: (map['source_language'] as String? ??
                  request.sourceLanguageCode)
              .toLowerCase(),
        );
      } catch (_) {
        return TranslationResult(
          translatedText: content.trim(),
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
      _testGateway(dio, config, apiKeyOrToken);
}

void _validateGateway(ProviderConfig config, String? token) {
  if (config.endpointUrl.trim().isEmpty ||
      config.endpointUrl.contains('matnbebin.example')) {
    throw const AiProviderException(
      category: MatnbebinErrorCategory.providerError,
      message:
          'Configure a live Custom Gateway URL or select a direct Cloud provider.',
    );
  }
  if (config.authMode == ProviderAuthMode.managedBackendToken &&
      (token == null || token.trim().isEmpty)) {
    throw const AiProviderException(
      category: MatnbebinErrorCategory.apiAuth,
      message: 'Session token or gateway API key is missing.',
    );
  }
}

String _cleanBase(String url) => url.trim().replaceAll(RegExp(r'/$'), '');

Future<ProviderTestResult> _testGateway(
  Dio dio,
  ProviderConfig config,
  String? token,
) async {
  if (config.endpointUrl.contains('matnbebin.example')) {
    return const ProviderTestResult(
      success: false,
      latencyMs: 0,
      errorMessage: 'Managed Backend URL not configured yet (Phase 2).',
    );
  }
  final sw = Stopwatch()..start();
  try {
    final base = _cleanBase(config.endpointUrl);
    final res = await dio.get<dynamic>(
      '$base/models',
      options: Options(
        headers: {
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
          'X-API-Version': '1',
        },
      ),
    );
    sw.stop();
    final code = res.statusCode ?? 500;
    return ProviderTestResult(
      success: code >= 200 && code < 300,
      latencyMs: sw.elapsedMilliseconds,
      statusCode: code,
      errorMessage: code >= 200 && code < 300 ? null : 'HTTP $code',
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
