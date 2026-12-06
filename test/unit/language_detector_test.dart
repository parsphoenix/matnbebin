import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/ai_services/pipeline/language_detector_impl.dart';

void main() {
  group('HybridLanguageDetector', () {
    late HybridLanguageDetector detector;

    setUp(() {
      detector = HybridLanguageDetector(mlKitIdentifier: null);
    });

    test('detects Persian script distinctly from Arabic', () async {
      final result = await detector.detectLanguage(
        'سلام، این زیرنویس آزمایشی برای برنامه متن‌ببین است.',
      );
      expect(result.languageCode, equals('fa'));
      expect(result.confidence, greaterThanOrEqualTo(0.65));
      expect(result.needsUserConfirmation, isFalse);
    });

    test('trusts high-confidence ASR language hint', () async {
      final result = await detector.detectLanguage(
        'Bonjour tout le monde',
        asrLanguageHint: 'fr-FR',
        asrConfidence: 0.91,
      );
      expect(result.languageCode, equals('fr'));
      expect(result.confidence, equals(0.91));
      expect(result.needsUserConfirmation, isFalse);
    });

    test('flags low confidence for user confirmation', () async {
      final result = await detector.detectLanguage(
        'hmm',
        asrLanguageHint: 'en',
        asrConfidence: 0.35,
      );
      expect(result.needsUserConfirmation, isTrue);
      expect(result.confidence, lessThan(0.65));
    });

    test('detects Cyrillic, Japanese, Korean, and CJK scripts', () async {
      expect(
        (await detector.detectLanguage('Привет, как дела сегодня?')).languageCode,
        equals('ru'),
      );
      expect(
        (await detector.detectLanguage('こんにちは、お元気ですか')).languageCode,
        equals('ja'),
      );
      expect(
        (await detector.detectLanguage('안녕하세요 반갑습니다')).languageCode,
        equals('ko'),
      );
      expect(
        (await detector.detectLanguage('你好世界欢迎使用')).languageCode,
        equals('zh'),
      );
    });
  });
}
