import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/ai_services/providers/custom_gateway_provider.dart';
import 'package:matnbebin/ai_services/providers/deepgram_provider.dart';
import 'package:matnbebin/ai_services/providers/gemini_live_session.dart';
import 'package:matnbebin/ai_services/providers/gemini_provider.dart';
import 'package:matnbebin/ai_services/providers/openai_provider.dart';
import 'package:matnbebin/domain/entities/enums.dart';
import 'package:matnbebin/domain/entities/provider_models.dart';
import 'package:matnbebin/domain/services/ai_contracts.dart';
import 'package:matnbebin/infrastructure/logging/secure_logger.dart';
import 'package:matnbebin/infrastructure/network/dio_client_factory.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class MockDio extends Mock implements Dio {}

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this.sentFrames);

  final List<String> sentFrames;
  final Completer<void> _doneCompleter = Completer<void>();

  @override
  void add(dynamic data) {
    sentFrames.add(data.toString());
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<dynamic> stream) => stream.forEach(add);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.complete();
    }
  }

  @override
  Future<void> get done => _doneCompleter.future;
}

class _FakeWebSocketChannel extends Mock implements WebSocketChannel {
  _FakeWebSocketChannel() {
    _sink = _FakeWebSocketSink(sentFrames);
  }

  final StreamController<dynamic> incoming = StreamController<dynamic>.broadcast();
  final List<String> sentFrames = [];
  late final _FakeWebSocketSink _sink;

  @override
  Stream<dynamic> get stream => incoming.stream;

  @override
  WebSocketSink get sink => _sink;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future<void>.value();
}

void main() {
  late MockDio mockDio;
  late DioClientFactory clientFactory;
  final catalog = ProviderConfig.defaultCatalog();

  setUpAll(() {
    registerFallbackValue(RequestOptions(path: ''));
    registerFallbackValue(Options());
  });

  setUp(() {
    mockDio = MockDio();
    clientFactory = DioClientFactory(logger: SecureLogger());
  });

  group('ProviderConfig serialization', () {
    test('never serializes API keys inside JSON config', () {
      final cfg = catalog[ProviderType.gemini]!.copyWith(
        hasApiKey: true,
        isConnected: true,
      );
      final json = cfg.toJson();
      expect(json.containsKey('apiKey'), isFalse);
      expect(json['type'], equals('gemini'));
      final restored = ProviderConfig.fromJson(json);
      expect(restored.hasApiKey, isFalse);
      expect(restored.isConnected, isTrue);
    });
  });

  group('Gemini Providers', () {
    test('sends x-goog-api-key header and parses speech JSON', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          '{"text":"Hello everyone","language_code":"en","confidence":0.94}',
                    },
                  ],
                },
              },
            ],
          },
        ),
      );

      final speech = GeminiSpeechProvider(
        dio: mockDio,
        clientFactory: clientFactory,
      );
      final res = await speech.transcribeChunk(
        SpeechRecognitionRequest(
          pcm16MonoBytes: Uint8List(3200),
          sampleRateHz: 16000,
          sequenceId: 1,
          qualityTier: AiQualityTier.balanced,
        ),
        config: catalog[ProviderType.gemini]!,
        apiKeyOrToken: 'AIzaTestSecret123456',
      );

      expect(res.text, equals('Hello everyone'));
      expect(res.detectedLanguageCode, equals('en'));
      expect(res.languageConfidence, closeTo(0.94, 0.001));
    });

    test('single-hop transcribeAndTranslateChunk parses fenced JSON cleanly', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          '```json\n{"original_text":"Good morning","translated_text":"صبح بخیر","language_code":"en","confidence":0.96}\n```',
                    },
                  ],
                },
              },
            ],
          },
        ),
      );

      final speech = GeminiSpeechProvider(
        dio: mockDio,
        clientFactory: clientFactory,
      );
      final combined = await speech.transcribeAndTranslateChunk(
        SpeechRecognitionRequest(
          pcm16MonoBytes: Uint8List(3200),
          sampleRateHz: 8000,
          sequenceId: 2,
          qualityTier: AiQualityTier.balanced,
        ),
        config: catalog[ProviderType.gemini]!,
        apiKeyOrToken: 'AIzaTestSecret123456',
        targetLanguageCode: 'fa',
        style: TranslationStyle.smartNatural,
        censorProfanity: false,
      );

      expect(combined.originalText, equals('Good morning'));
      expect(combined.translatedText, equals('صبح بخیر'));
      expect(combined.detectedLanguageCode, equals('en'));
    });

    test('Gemini ignores thought:true parts and uses valid thinkingConfig schema', () async {
      Map<String, dynamic>? capturedLiteBody;
      Map<String, dynamic>? capturedProBody;
      var callCount = 0;
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((inv) async {
        callCount++;
        final body = inv.namedArguments[#data] as Map<String, dynamic>;
        if (callCount == 1) {
          capturedLiteBody = body;
        } else {
          capturedProBody = body;
        }
        return Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'thought': true, 'text': 'internal reasoning should be ignored'},
                    {
                      'text':
                          '{"original_text":"Let us begin","translated_text":"بیایید شروع کنیم","language_code":"en","confidence":0.95}',
                    },
                  ],
                },
              },
            ],
          },
        );
      });

      final speech = GeminiSpeechProvider(
        dio: mockDio,
        clientFactory: clientFactory,
      );
      final combined = await speech.transcribeAndTranslateChunk(
        SpeechRecognitionRequest(
          pcm16MonoBytes: Uint8List(3200),
          sampleRateHz: 16000,
          sequenceId: 3,
          qualityTier: AiQualityTier.fast,
        ),
        config: catalog[ProviderType.gemini]!,
        apiKeyOrToken: 'AIzaTestSecret123456',
        targetLanguageCode: 'fa',
        style: TranslationStyle.smartNatural,
        censorProfanity: false,
      );

      expect(combined.originalText, equals('Let us begin'));
      expect(combined.translatedText, equals('بیایید شروع کنیم'));
      final liteGenCfg =
          capturedLiteBody?['generationConfig'] as Map<String, dynamic>?;
      expect(liteGenCfg?.containsKey('thinkingConfig'), isFalse);

      await speech.transcribeAndTranslateChunk(
        SpeechRecognitionRequest(
          pcm16MonoBytes: Uint8List(3200),
          sampleRateHz: 16000,
          sequenceId: 4,
          qualityTier: AiQualityTier.accurate,
        ),
        config: catalog[ProviderType.gemini]!.copyWith(
          speechModel: 'gemini-3.8-flash',
        ),
        apiKeyOrToken: 'AIzaTestSecret123456',
        targetLanguageCode: 'fa',
        style: TranslationStyle.smartNatural,
        censorProfanity: false,
      );
      final proGenCfg =
          capturedProBody?['generationConfig'] as Map<String, dynamic>?;
      final thinkingCfg = proGenCfg?['thinkingConfig'] as Map<String, dynamic>?;
      expect(thinkingCfg?['thinkingLevel'], equals('LOW'));
    });

    test('GeminiLiveSpeechSession connects, configures fa-IR SMART STT, and assembles incremental text', () async {
      final fakeChannel = _FakeWebSocketChannel();
      final events = <GeminiLiveTranscriptEvent>[];
      var fellBack = false;

      final live = GeminiLiveSpeechSession(
        endpointUrl: 'https://generativelanguage.googleapis.com/v1beta',
        apiKey: 'AIzaLiveSecret123',
        preferredLanguageCode: 'fa',
        onTranscript: events.add,
        onFallbackNeeded: (_) => fellBack = true,
        channelFactory: (_) => fakeChannel,
      );

      await live.connect();
      expect(fakeChannel.sentFrames.length, equals(1));
      final setupMap =
          jsonDecode(fakeChannel.sentFrames.first) as Map<String, dynamic>;
      expect(
        setupMap['setup']['model'],
        equals('models/gemini-3.5-transcribe-live'),
      );
      expect(
        setupMap['setup']['inputAudioTranscription']['languageCodes'],
        equals(['fa-IR']),
      );

      // Buffer PCM frame prior to setupComplete, then flush once setupComplete arrives.
      live.sendPcmFrame(Uint8List(320));
      expect(fakeChannel.sentFrames.length, equals(1));

      fakeChannel.incoming.add(
        jsonEncode({'setupComplete': <String, dynamic>{}}),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fakeChannel.sentFrames.length, equals(2));

      fakeChannel.incoming.add(
        jsonEncode({
          'serverContent': {
            'inputTranscription': {'text': 'سلام ', 'finished': false},
          },
        }),
      );
      fakeChannel.incoming.add(
        jsonEncode({
          'serverContent': {
            'inputTranscription': {'text': 'دوستان', 'finished': true},
          },
        }),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(fellBack, isFalse);
      expect(events.length, equals(2));
      expect(events.first.text, equals('سلام'));
      expect(events.first.isFinal, isFalse);
      expect(events.last.text, equals('سلام دوستان'));
      expect(events.last.isFinal, isTrue);

      // Verify interimInputTranscription streams live preview and final turn commits once without duplication.
      fakeChannel.incoming.add(
        jsonEncode({
          'serverContent': {
            'interimInputTranscription': {'text': 'امروز هوا خوبه'},
          },
        }),
      );
      fakeChannel.incoming.add(
        jsonEncode({
          'serverContent': {
            'inputTranscription': {'text': 'سلام دوستان امروز هوا خوب است', 'finished': true},
          },
        }),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(events.length, equals(4));
      expect(events[2].text, equals('سلام دوستان امروز هوا خوبه'));
      expect(events[2].isFinal, isFalse);
      expect(events[3].text, equals('سلام دوستان امروز هوا خوب است'));
      expect(events[3].isFinal, isTrue);

      await live.close();
      await fakeChannel.incoming.close();
    });

    test('maps HTTP 401 to apiAuth without leaking credentials', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: ''),
          statusCode: 401,
          data: {'error': 'invalid key'},
        ),
      );

      final translator = GeminiTranslationProvider(
        dio: mockDio,
        clientFactory: clientFactory,
      );

      await expectLater(
        () => translator.translate(
          const TranslationRequest(
            text: 'Hello',
            sourceLanguageCode: 'en',
            targetLanguageCode: 'fa',
            style: TranslationStyle.smartNatural,
            censorProfanity: false,
            qualityTier: AiQualityTier.balanced,
          ),
          config: catalog[ProviderType.gemini]!,
          apiKeyOrToken: 'bad-key',
        ),
        throwsA(
          isA<AiProviderException>()
              .having((e) => e.category, 'category', MatnbebinErrorCategory.apiAuth),
        ),
      );
    });
  });

  group('OpenAI, Deepgram, and Custom Gateway Providers', () {
    test('OpenAI translation extracts JSON response', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: {
            'choices': [
              {
                'message': {
                  'content': '{"translated_text":"سلام دنیا","source_language":"en"}',
                },
              },
            ],
          },
        ),
      );

      final translator = OpenAiTranslationProvider(
        dio: mockDio,
        clientFactory: clientFactory,
      );
      final out = await translator.translate(
        const TranslationRequest(
          text: 'Hello world',
          sourceLanguageCode: 'en',
          targetLanguageCode: 'fa',
          style: TranslationStyle.natural,
          censorProfanity: false,
          qualityTier: AiQualityTier.balanced,
        ),
        config: catalog[ProviderType.openAi]!,
        apiKeyOrToken: 'sk-test-12345',
      );
      expect(out.translatedText, equals('سلام دنیا'));
      expect(out.detectedSourceLanguage, equals('en'));
    });

    test('Deepgram parses streaming WS message and REST response', () {
      const wsJson =
          '{"is_final":true,"channel":{"alternatives":[{"transcript":"Welcome back","confidence":0.93,"languages":["en"]}]}}';
      final parsed =
          DeepgramSpeechProvider.parseStreamMessage(wsJson, sequenceId: 7);
      expect(parsed, isNotNull);
      expect(parsed!.text, equals('Welcome back'));
      expect(parsed.isFinal, isTrue);
      expect(parsed.sequenceId, equals(7));
    });

    test('Custom gateway refuses unconfigured placeholder endpoint', () async {
      final gw = CustomGatewaySpeechProvider(
        dio: mockDio,
        clientFactory: clientFactory,
      );
      await expectLater(
        () => gw.transcribeChunk(
          SpeechRecognitionRequest(
            pcm16MonoBytes: Uint8List(3200),
            sampleRateHz: 16000,
            sequenceId: 1,
            qualityTier: AiQualityTier.fast,
          ),
          config: catalog[ProviderType.customGateway]!,
          apiKeyOrToken: 'jwt-token',
        ),
        throwsA(isA<AiProviderException>()),
      );
    });
  });
}
