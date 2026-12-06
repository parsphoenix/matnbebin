import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/ai_services/pipeline/subtitle_stabilizer.dart';
import 'package:matnbebin/ai_services/pipeline/wav_encoder.dart';
import 'package:matnbebin/ai_services/providers/translation_prompt_builder.dart';
import 'package:matnbebin/ai_services/vad/energy_vad_detector.dart';
import 'package:matnbebin/domain/entities/enums.dart';
import 'package:matnbebin/domain/entities/subtitle_models.dart';
import 'package:matnbebin/domain/services/ai_contracts.dart';

void main() {
  group('SubtitleStabilizer', () {
    late SubtitleStabilizer stabilizer;

    setUp(() {
      stabilizer = SubtitleStabilizer(maxContextHistory: 2);
    });

    test('suppresses exact duplicates and trims word overlap', () {
      expect(
        stabilizer.deduplicateSegment('Hello world how are you', isFinal: true),
        equals('Hello world how are you'),
      );
      expect(
        stabilizer.deduplicateSegment('hello world how are you', isFinal: true),
        isNull,
      );
      expect(
        stabilizer.deduplicateSegment(
          'how are you doing today',
          isFinal: true,
        ),
        equals('doing today'),
      );
    });

    test('retains bounded context window and clamps long lines', () {
      stabilizer.deduplicateSegment('First sentence here.', isFinal: true);
      stabilizer.deduplicateSegment('Second sentence here.', isFinal: true);
      stabilizer.deduplicateSegment('Third sentence here.', isFinal: true);

      expect(stabilizer.recentContext.length, equals(2));
      expect(
        stabilizer.recentContext,
        equals(['Second sentence here.', 'Third sentence here.']),
      );

      final longText = List.filled(25, 'word').join(' ');
      final clamped = SubtitleStabilizer.clampForLines(longText, maxLines: 2);
      expect(clamped.startsWith('...'), isTrue);
      expect(clamped.length, lessThanOrEqualTo(92));
    });

    test('prevents duplicate cue emission', () {
      final cue = SubtitleCue(
        sequenceId: 1,
        originalText: 'Hi',
        translatedText: 'سلام',
        detectedLanguageCode: 'en',
        languageConfidence: 0.9,
        targetLanguageCode: 'fa',
        isFinal: true,
        isPaused: false,
        timestamp: DateTime(2026),
      );
      expect(stabilizer.shouldEmitCue(cue), isTrue);
      expect(stabilizer.shouldEmitCue(cue), isFalse);
      expect(stabilizer.shouldEmitCue(cue.copyWith(isPaused: true)), isTrue);
    });

    test('accumulateRolling keeps ongoing Persian sentence readable across chunks', () {
      final first = stabilizer.accumulateRolling(
        'سلام دوستان عزیز',
        isFinal: true,
        maxLines: 2,
      );
      expect(first, equals('سلام دوستان عزیز'));

      final second = stabilizer.accumulateRolling(
        'عزیز امروز می‌خواهیم درباره هوش مصنوعی',
        isFinal: true,
        maxLines: 2,
      );
      expect(second, equals('سلام دوستان عزیز امروز می‌خواهیم درباره هوش مصنوعی'));

      final jumped = stabilizer.accumulateRolling(
        'و حالا بخش بعدی ویدیو',
        isFinal: true,
        maxLines: 2,
        resyncedJump: true,
      );
      expect(jumped, contains('… و حالا بخش بعدی ویدیو'));
    });
  });

  group('TranslationPromptBuilder', () {
    test('does not censor profanity by default and includes context', () {
      const request = TranslationRequest(
        text: 'What the hell is happening?',
        sourceLanguageCode: 'en',
        targetLanguageCode: 'fa',
        style: TranslationStyle.smartNatural,
        censorProfanity: false,
        qualityTier: AiQualityTier.balanced,
        recentContext: ['We just arrived at the gate.'],
      );
      final system = TranslationPromptBuilder.buildSystemPrompt(request);
      final user = TranslationPromptBuilder.buildUserPrompt(request);

      expect(system, contains('Do NOT censor'));
      expect(system, contains('Smart Natural Translation'));
      expect(user, contains('We just arrived at the gate.'));
      expect(user, contains('What the hell is happening?'));
    });

    test('instructs censoring when enabled', () {
      const request = TranslationRequest(
        text: 'Test',
        sourceLanguageCode: 'en',
        targetLanguageCode: 'fa',
        style: TranslationStyle.formal,
        censorProfanity: true,
        qualityTier: AiQualityTier.fast,
      );
      final system = TranslationPromptBuilder.buildSystemPrompt(request);
      expect(system, contains('Replace explicit profanity'));
      expect(system, contains('formal register'));
    });
  });

  group('WavEncoder & EnergyVadDetector', () {
    test('encodes valid RIFF WAV header in memory', () {
      final pcm = Uint8List(3200); // 100ms at 16kHz 16-bit mono
      final wav = WavEncoder.encodePcm16Mono(pcm, sampleRateHz: 16000);
      expect(wav.length, equals(3244));
      expect(String.fromCharCodes(wav.sublist(0, 4)), equals('RIFF'));
      expect(String.fromCharCodes(wav.sublist(8, 12)), equals('WAVE'));
      expect(
        WavEncoder.durationSeconds(pcm.length, sampleRateHz: 16000),
        closeTo(0.1, 0.0001),
      );

      final downsampled = WavEncoder.downsample16kTo8k(pcm);
      expect(downsampled.length, equals(1600));

      final quiet = Uint8List(3200);
      final qbd = ByteData.sublistView(quiet);
      for (var i = 0; i < 1600; i++) {
        qbd.setInt16(i * 2, i.isEven ? 24 : -24, Endian.little);
      }
      final boosted = WavEncoder.normalizePcm16Agc(quiet);
      final boostedPeak = ByteData.sublistView(boosted).getInt16(0, Endian.little).abs();
      expect(boostedPeak, greaterThan(500));

      final zeros = WavEncoder.normalizePcm16Agc(Uint8List(3200));
      expect(zeros.every((b) => b == 0), isTrue);
    });

    test('distinguishes zeroed silence from active speech', () {
      final vad = EnergyVadDetector();
      final silent = Uint8List(3200);
      final decisionSilent = vad.evaluatePcm16(silent);
      expect(decisionSilent.hasSpeech, isFalse);
      expect(decisionSilent.isAllZeroSilence, isTrue);
      expect(vad.consecutiveZeroFrames, equals(1));

      final speech = Uint8List(3200);
      final bd = ByteData.sublistView(speech);
      for (var i = 0; i < 1600; i++) {
        bd.setInt16(i * 2, i.isEven ? 3500 : -3500, Endian.little);
      }
      final decisionSpeech = vad.evaluatePcm16(speech);
      expect(decisionSpeech.hasSpeech, isTrue);
      expect(decisionSpeech.isAllZeroSilence, isFalse);
      expect(vad.consecutiveZeroFrames, equals(0));

      // Digital system playback detector picks up ultra-low-volume dialogue (~16 amplitude).
      final playbackVad =
          EnergyVadDetector.forSourceMode(AudioSourceMode.systemPlayback);
      final softDialogue = Uint8List(3200);
      final sbd = ByteData.sublistView(softDialogue);
      for (var i = 0; i < 1600; i++) {
        sbd.setInt16(i * 2, i.isEven ? 16 : -16, Endian.little);
      }
      expect(playbackVad.evaluatePcm16(softDialogue).hasSpeech, isTrue);
    });
  });
}
