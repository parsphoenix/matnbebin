import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/services/ai_contracts.dart';
import '../../infrastructure/network/dio_client_factory.dart';
import '../pipeline/wav_encoder.dart';

/// Deepgram Nova-3 speech-to-text adapter supporting chunked REST & streaming WS.
class DeepgramSpeechProvider implements SpeechProvider {
  DeepgramSpeechProvider({required this.dio, required this.clientFactory});

  final Dio dio;
  final DioClientFactory clientFactory;

  @override
  ProviderType get type => ProviderType.deepgram;

  @override
  Future<SpeechRecognitionResult> transcribeChunk(
    SpeechRecognitionRequest request, {
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    if (apiKeyOrToken == null || apiKeyOrToken.trim().isEmpty) {
      throw const AiProviderException(
        category: MatnbebinErrorCategory.apiAuth,
        message: 'API key is missing for Deepgram.',
      );
    }
    final base = config.endpointUrl.trim().replaceAll(RegExp(r'/$'), '');
    final model = config.speechModel.isNotEmpty ? config.speechModel : 'nova-3';
    final wavBytes = WavEncoder.encodePcm16Mono(
      request.pcm16MonoBytes,
      sampleRateHz: request.sampleRateHz,
    );

    final queryParams = <String, dynamic>{
      'model': model,
      'smart_format': 'true',
      if (request.preferredLanguageCode != null &&
          request.preferredLanguageCode != 'auto')
        'language': request.preferredLanguageCode
      else
        'detect_language': 'true',
    };

    return clientFactory.executeWithBackoff(() async {
      final response = await dio.post<Map<String, dynamic>>(
        '$base/listen',
        queryParameters: queryParams,
        data: wavBytes,
        options: Options(
          headers: {
            'Authorization': 'Token $apiKeyOrToken',
            'Content-Type': 'audio/wav',
          },
        ),
      );
      final status = response.statusCode ?? 500;
      if (status < 200 || status >= 300 || response.data == null) {
        throw DioClientFactory.mapHttpStatus(
          status,
          response.data?.toString() ?? '',
        );
      }

      final results = response.data!['results'] as Map<String, dynamic>?;
      final channels = results?['channels'] as List<dynamic>?;
      final firstChannel = channels?.firstOrNull as Map<String, dynamic>?;
      final alternatives = firstChannel?['alternatives'] as List<dynamic>?;
      final best = alternatives?.firstOrNull as Map<String, dynamic>?;
      final transcript = (best?['transcript'] as String? ?? '').trim();
      final detectedLang = (firstChannel?['detected_language'] as String? ??
              request.preferredLanguageCode ??
              'en')
          .toLowerCase();
      final langConf =
          (firstChannel?['language_confidence'] as num?)?.toDouble() ?? 0.85;

      return SpeechRecognitionResult(
        text: transcript,
        detectedLanguageCode: detectedLang == 'auto' ? 'en' : detectedLang,
        languageConfidence: langConf.clamp(0.0, 1.0),
        isFinal: true,
        audioDurationSeconds: WavEncoder.durationSeconds(
          request.pcm16MonoBytes.length,
          sampleRateHz: request.sampleRateHz,
        ),
        sequenceId: request.sequenceId,
      );
    });
  }

  /// Opens a real-time Deepgram Nova-3 WebSocket stream (`fa` supported natively).
  WebSocketChannel openStreamingSession({
    required String apiKey,
    String model = 'nova-3',
    String? languageCode,
    int sampleRateHz = 16000,
  }) {
    final normalized = languageCode?.trim().toLowerCase();
    final lang = (normalized == null || normalized.isEmpty || normalized == 'auto')
        ? 'multi'
        : normalized;
    final uri = Uri.parse(
      'wss://api.deepgram.com/v1/listen?model=$model&language=$lang&encoding=linear16&sample_rate=$sampleRateHz&channels=1&interim_results=true&smart_format=true',
    );
    return IOWebSocketChannel.connect(
      uri,
      headers: {'Authorization': 'Token $apiKey'},
    );
  }

  /// Parses an incoming Deepgram WebSocket JSON payload into [SpeechRecognitionResult].
  static SpeechRecognitionResult? parseStreamMessage(
    dynamic rawMessage, {
    required int sequenceId,
  }) {
    if (rawMessage is! String) return null;
    try {
      final map = jsonDecode(rawMessage) as Map<String, dynamic>;
      final channel = map['channel'] as Map<String, dynamic>?;
      final alts = channel?['alternatives'] as List<dynamic>?;
      final best = alts?.firstOrNull as Map<String, dynamic>?;
      final transcript = (best?['transcript'] as String? ?? '').trim();
      if (transcript.isEmpty) return null;
      final isFinal = map['is_final'] as bool? ?? false;
      final langs = best?['languages'] as List<dynamic>?;
      final lang = (langs?.firstOrNull as String? ?? 'en').toLowerCase();
      final conf = (best?['confidence'] as num?)?.toDouble() ?? 0.85;
      return SpeechRecognitionResult(
        text: transcript,
        detectedLanguageCode: lang,
        languageConfidence: conf,
        isFinal: isFinal,
        audioDurationSeconds: 0,
        sequenceId: sequenceId,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ProviderTestResult> testConnection({
    required ProviderConfig config,
    String? apiKeyOrToken,
  }) async {
    if (apiKeyOrToken == null || apiKeyOrToken.trim().isEmpty) {
      return const ProviderTestResult(
        success: false,
        latencyMs: 0,
        errorMessage: 'API key is empty.',
      );
    }
    final sw = Stopwatch()..start();
    try {
      final base = config.endpointUrl.trim().replaceAll(RegExp(r'/$'), '');
      final res = await dio.get<dynamic>(
        '$base/projects',
        options: Options(headers: {'Authorization': 'Token $apiKeyOrToken'}),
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

  /// Sends raw PCM bytes over an active [WebSocketChannel].
  static void pushAudioFrame(WebSocketChannel channel, Uint8List pcmBytes) {
    channel.sink.add(pcmBytes);
  }
}
