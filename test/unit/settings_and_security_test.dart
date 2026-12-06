import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/data/datasources/settings_storage.dart';
import 'package:matnbebin/domain/entities/app_settings.dart';
import 'package:matnbebin/domain/entities/enums.dart';
import 'package:matnbebin/domain/entities/subtitle_models.dart';
import 'package:matnbebin/infrastructure/logging/secure_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppSettings & SettingsStorage', () {
    test('defaults enforce privacy by design', () {
      final defaults = AppSettings.defaults();
      expect(defaults.transcriptSavingEnabled, isFalse);
      expect(defaults.cloudAudioConsentAccepted, isFalse);
      expect(defaults.censorProfanity, isFalse);
      expect(defaults.qualityTier, equals(AiQualityTier.fast));
      expect(defaults.speechSourceLanguage, equals('fa'));
      expect(defaults.targetLanguageCode, equals('fa'));
      expect(defaults.outputMode, equals(SubtitleOutputMode.original));
      expect(defaults.translationStyle, equals(TranslationStyle.smartNatural));
      expect(defaults.themePreference, equals(AppThemePreference.dark));
      expect(defaults.activationMode, equals(ActivationMode.autoSupportedApps));
      expect(defaults.subtitleStyle.backgroundOpacity, closeTo(0.45, 0.001));
    });

    test('persists settings across restarts and resets cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = SettingsStorage();

      final customized = AppSettings.defaults().copyWith(
        onboardingCompleted: true,
        uiLanguage: AppLanguage.fa,
        targetLanguageCode: 'en',
        aiMode: AiProcessingMode.onDevice,
        qualityTier: AiQualityTier.accurate,
        subtitleStyle: SubtitleStyleConfig.defaults().copyWith(
          fontSize: 22,
          maxLines: 3,
          positionLocked: true,
        ),
      );
      await storage.saveSettings(customized);

      final reloadedStorage = SettingsStorage();
      final loaded = await reloadedStorage.loadSettings();
      expect(loaded.onboardingCompleted, isTrue);
      expect(loaded.uiLanguage, equals(AppLanguage.fa));
      expect(loaded.targetLanguageCode, equals('en'));
      expect(loaded.aiMode, equals(AiProcessingMode.onDevice));
      expect(loaded.qualityTier, equals(AiQualityTier.accurate));
      expect(loaded.subtitleStyle.fontSize, equals(22));
      expect(loaded.subtitleStyle.maxLines, equals(3));
      expect(loaded.subtitleStyle.positionLocked, isTrue);

      final reset = await reloadedStorage.resetDefaults();
      expect(reset.uiLanguage, equals(AppLanguage.system));
      expect(reset.qualityTier, equals(AiQualityTier.fast));
      expect(reset.subtitleStyle, equals(SubtitleStyleConfig.defaults()));
    });
  });

  group('SecureLogger', () {
    test('redacts Bearer tokens, OpenAI keys, and Gemini keys', () {
      const raw =
          'Header Authorization: Bearer eyJhbGciOi.12345 sk-proj-abcdef1234567890 AIzaSyDummySecretKey123456';
      final sanitized = SecureLogger.redact(raw);

      expect(sanitized, isNot(contains('eyJhbGciOi')));
      expect(sanitized, isNot(contains('sk-proj-abcdef1234567890')));
      expect(sanitized, isNot(contains('AIzaSyDummySecretKey123456')));
      expect(sanitized, contains('[REDACTED]'));
    });
  });
}
