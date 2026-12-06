import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Factory signature allowing tests to inject mock [WebSocketChannel] instances.
typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

/// Live transcription update emitted from Gemini BidiGenerateContent WebSocket.
class GeminiLiveTranscriptEvent {
  const GeminiLiveTranscriptEvent({
    required this.text,
    required this.isFinal,
    required this.languageCode,
  });

  final String text;
  final bool isFinal;
  final String languageCode;
}

/// Real-time bidirectional WebSocket streaming session targeting Google's
/// `gemini-3.5-transcribe-live` Live API model for sub-second Persian and
/// multilingual speech captions without chunk-wait gaps.
class GeminiLiveSpeechSession {
  GeminiLiveSpeechSession({
    required this.endpointUrl,
    required this.apiKey,
    this.model = 'gemini-3.5-transcribe-live',
    this.preferredLanguageCode,
    required this.onTranscript,
    required this.onFallbackNeeded,
    WebSocketChannelFactory? channelFactory,
  }) : _channelFactory = channelFactory ?? WebSocketChannel.connect;

  final String endpointUrl;
  final String apiKey;
  final String model;
  final String? preferredLanguageCode;
  final void Function(GeminiLiveTranscriptEvent event) onTranscript;
  final void Function(String reason) onFallbackNeeded;
  final WebSocketChannelFactory _channelFactory;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _setupTimeout;

  final List<Uint8List> _pendingBeforeSetup = [];
  int _pendingBytes = 0;
  final StringBuffer _committedHistory = StringBuffer();
  final StringBuffer _partialTurn = StringBuffer();
  String _speculativeInterim = '';

  bool _setupComplete = false;
  bool _closed = false;
  bool _fallbackTriggered = false;

  bool get isReady => _setupComplete && !_closed;

  /// Maps short ISO language codes to Live API BCP-47 tags.
  static String? toBcp47Hint(String? code) {
    if (code == null || code.trim().isEmpty || code == 'auto') return null;
    final clean = code.trim().toLowerCase();
    return switch (clean) {
      'fa' => 'fa-IR',
      'en' => 'en-US',
      'ar' => 'ar-XA',
      'tr' => 'tr-TR',
      'fr' => 'fr-FR',
      'de' => 'de-DE',
      'es' => 'es-ES',
      'ru' => 'ru-RU',
      'ja' => 'ja-JP',
      'ko' => 'ko-KR',
      'zh' => 'zh-CN',
      'hi' => 'hi-IN',
      _ => clean,
    };
  }

  /// Opens the persistent WSS socket and transmits `BidiGenerateContentSetup`.
  Future<void> connect() async {
    if (_closed) return;
    final cleanHost = Uri.tryParse(endpointUrl.trim())?.host ?? '';
    if (cleanHost.isEmpty || apiKey.trim().isEmpty) {
      _triggerFallback('Live API endpoint or API key missing');
      return;
    }

    final wssUri = Uri(
      scheme: 'wss',
      host: cleanHost,
      path:
          '/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent',
      queryParameters: {'key': apiKey.trim()},
    );

    try {
      final channel = _channelFactory(wssUri);
      _channel = channel;

      _sub = channel.stream.listen(
        _handleServerFrame,
        onError: (Object err) {
          _triggerFallback('WebSocket stream error: $err');
        },
        onDone: () {
          if (!_closed) {
            _triggerFallback('WebSocket closed by server');
          }
        },
      );

      final modelName = model.startsWith('models/') ? model : 'models/$model';
      final bcp47 = toBcp47Hint(preferredLanguageCode);
      final setupFrame = {
        'setup': {
          'model': modelName,
          'generationConfig': {
            'responseModalities': ['TEXT'],
          },
          'realtimeInputConfig': {
            'automaticActivityDetection': {
              'disabled': false,
              'startOfSpeechSensitivity': 'START_SENSITIVITY_HIGH',
              'endOfSpeechSensitivity': 'END_SENSITIVITY_HIGH',
              'prefixPaddingMs': 100,
              'silenceDurationMs': 320,
            },
          },
          'inputAudioTranscription': {
            'mode': 'VERBATIM',
            if (bcp47 != null) 'languageCodes': [bcp47],
          },
        },
      };
      channel.sink.add(jsonEncode(setupFrame));

      _setupTimeout?.cancel();
      _setupTimeout = Timer(const Duration(milliseconds: 5000), () {
        if (!_setupComplete && !_closed) {
          _triggerFallback('Gemini Live handshake timeout');
        }
      });
    } catch (e) {
      _triggerFallback('WebSocket init failed: $e');
    }
  }

  /// Streams a 16 kHz mono 16-bit PCM frame immediately over the socket.
  void sendPcmFrame(Uint8List pcm16kMono) {
    if (_closed || pcm16kMono.isEmpty) return;
    if (!_setupComplete) {
      // Buffer briefly during ~250ms WebSocket handshake (cap ~750ms = 24 KB).
      _pendingBeforeSetup.add(pcm16kMono);
      _pendingBytes += pcm16kMono.length;
      while (_pendingBytes > 24000 && _pendingBeforeSetup.isNotEmpty) {
        final removed = _pendingBeforeSetup.removeAt(0);
        _pendingBytes -= removed.length;
      }
      return;
    }
    _dispatchPcm(pcm16kMono);
  }

  /// Signals end-of-speech pause so the server finalizes trailing words cleanly.
  void signalAudioPause() {
    if (!_setupComplete || _closed) return;
    try {
      _channel?.sink.add(
        jsonEncode({
          'realtimeInput': {'audioStreamEnd': true},
        }),
      );
    } catch (_) {}
  }

  void _dispatchPcm(Uint8List pcm) {
    final ch = _channel;
    if (ch == null || _closed) return;
    try {
      ch.sink.add(
        jsonEncode({
          'realtimeInput': {
            'audio': {
              'mimeType': 'audio/pcm;rate=16000',
              'data': base64Encode(pcm),
            },
          },
        }),
      );
    } catch (e) {
      _triggerFallback('WebSocket send failed: $e');
    }
  }

  void _handleServerFrame(dynamic raw) {
    if (_closed) return;
    try {
      final textFrame = raw is String
          ? raw
          : utf8.decode(raw as List<int>, allowMalformed: true);
      final payload = jsonDecode(textFrame) as Map<String, dynamic>;

      if (payload.containsKey('setupComplete')) {
        _setupComplete = true;
        _setupTimeout?.cancel();
        for (final buffered in _pendingBeforeSetup) {
          _dispatchPcm(buffered);
        }
        _pendingBeforeSetup.clear();
        _pendingBytes = 0;
        return;
      }

      if (payload['error'] != null) {
        _triggerFallback('Live API server error: ${payload['error']}');
        return;
      }

      final serverContent = payload['serverContent'] as Map<String, dynamic>?;
      final interimTx = (serverContent?['interimInputTranscription'] ??
          payload['interimInputTranscription']) as Map<String, dynamic>?;
      final inputTx = (serverContent?['inputTranscription'] ??
          payload['inputTranscription']) as Map<String, dynamic>?;
      final turnComplete = serverContent?['turnComplete'] == true;
      final txFinished = inputTx?['finished'] == true || turnComplete;

      final interimText = (interimTx?['text'] as String?)?.trim() ?? '';
      final finalDelta = (inputTx?['text'] as String?)?.trim() ?? '';
      final lang =
          (preferredLanguageCode == null || preferredLanguageCode == 'auto')
              ? 'fa'
              : preferredLanguageCode!;

      if (finalDelta.isNotEmpty) {
        _speculativeInterim = '';
        _mergeTurnText(finalDelta, isFinished: txFinished);
        final assembled = _combineVisibleText();
        if (assembled.isNotEmpty) {
          onTranscript(
            GeminiLiveTranscriptEvent(
              text: assembled,
              isFinal: txFinished,
              languageCode: lang,
            ),
          );
        }
      } else if (interimText.isNotEmpty) {
        _speculativeInterim =
            interimText.replaceAll(RegExp(r'\s+'), ' ').trim();
        final assembled = _combineVisibleText();
        if (assembled.isNotEmpty) {
          onTranscript(
            GeminiLiveTranscriptEvent(
              text: assembled,
              isFinal: false,
              languageCode: lang,
            ),
          );
        }
      } else if (txFinished && _combineVisibleText().isNotEmpty) {
        if (_partialTurn.isNotEmpty) {
          _appendHistoryWords(_partialTurn.toString());
          _partialTurn.clear();
        } else if (_speculativeInterim.isNotEmpty) {
          _appendHistoryWords(_speculativeInterim);
        }
        _speculativeInterim = '';
        final assembled = _combineVisibleText();
        onTranscript(
          GeminiLiveTranscriptEvent(
            text: assembled,
            isFinal: true,
            languageCode: lang,
          ),
        );
      }

      if (txFinished && _committedHistory.length > 380) {
        final full = _committedHistory.toString();
        _committedHistory
          ..clear()
          ..write(full.substring(full.length - 260));
      }
    } catch (_) {
      // Ignore non-JSON or unrecognized keepalive frames safely.
    }
  }

  void _mergeTurnText(String incomingRaw, {required bool isFinished}) {
    final incoming = incomingRaw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (incoming.isEmpty) return;

    final committed = _committedHistory.toString().trim();
    if (committed.isNotEmpty) {
      final prefixLen = committed.length < 18 ? committed.length : 18;
      if (incoming.toLowerCase().startsWith(
            committed.substring(0, prefixLen).toLowerCase(),
          )) {
        // Cumulative SMART-mode buffer already includes committed history.
        _committedHistory
          ..clear()
          ..write(incoming);
        _partialTurn.clear();
        return;
      }
    }

    final currentPartial = _partialTurn.toString().trim();
    final mergedTurn = currentPartial.isEmpty
        ? incoming
        : (incoming.toLowerCase().startsWith(currentPartial.toLowerCase())
            ? incoming
            : '$currentPartial $incoming');

    if (isFinished) {
      _appendHistoryWords(mergedTurn);
      _partialTurn.clear();
    } else {
      _partialTurn
        ..clear()
        ..write(mergedTurn);
    }
  }

  void _appendHistoryWords(String text) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return;
    if (_committedHistory.isNotEmpty) {
      _committedHistory.write(' ');
    }
    _committedHistory.write(clean);
  }

  String _combineVisibleText() {
    final committed =
        _committedHistory.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    final partial =
        _partialTurn.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    final tail = partial.isNotEmpty
        ? partial
        : _speculativeInterim.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (committed.isEmpty) return tail;
    if (tail.isEmpty) return committed;
    return '$committed $tail';
  }

  void _triggerFallback(String reason) {
    if (_closed || _fallbackTriggered) return;
    _fallbackTriggered = true;
    onFallbackNeeded(reason);
  }

  Future<void> close() async {
    _closed = true;
    _setupTimeout?.cancel();
    _pendingBeforeSetup.clear();
    _pendingBytes = 0;
    try {
      await _sub?.cancel();
    } catch (_) {}
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}
