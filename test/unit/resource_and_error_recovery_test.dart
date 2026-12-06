import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/application/error_recovery_coordinator.dart';
import 'package:matnbebin/application/resource_policy_coordinator.dart';
import 'package:matnbebin/domain/entities/app_settings.dart';
import 'package:matnbebin/domain/entities/enums.dart';
import 'package:matnbebin/domain/services/ai_contracts.dart';
import 'package:matnbebin/infrastructure/logging/secure_logger.dart';

void main() {
  group('ResourcePolicyCoordinator', () {
    const coordinator = ResourcePolicyCoordinator();

    test('maintains fast live defaults and balanced pacing when selected', () {
      final fastPolicy = coordinator.evaluate(
        settings: AppSettings.defaults(),
        thermalLevel: ThermalLevel.nominal,
        systemLowPower: false,
        availableMemoryMb: 2048,
      );
      expect(fastPolicy.effectiveQualityTier, equals(AiQualityTier.fast));
      expect(fastPolicy.isThrottled, isFalse);
      expect(fastPolicy.chunkDurationMs, equals(650));

      final balancedPolicy = coordinator.evaluate(
        settings: AppSettings.defaults().copyWith(qualityTier: AiQualityTier.balanced),
        thermalLevel: ThermalLevel.nominal,
        systemLowPower: false,
        availableMemoryMb: 2048,
      );
      expect(balancedPolicy.effectiveQualityTier, equals(AiQualityTier.balanced));
      expect(balancedPolicy.chunkDurationMs, equals(800));
    });

    test('steps down quality tier on battery saver or critical thermals', () {
      final batteryPolicy = coordinator.evaluate(
        settings: AppSettings.defaults().copyWith(
          qualityTier: AiQualityTier.accurate,
          batterySaver: true,
        ),
        thermalLevel: ThermalLevel.nominal,
        systemLowPower: false,
        availableMemoryMb: 2048,
      );
      expect(batteryPolicy.effectiveQualityTier, equals(AiQualityTier.balanced));
      expect(batteryPolicy.isThrottled, isTrue);

      final criticalPolicy = coordinator.evaluate(
        settings: AppSettings.defaults().copyWith(
          qualityTier: AiQualityTier.accurate,
        ),
        thermalLevel: ThermalLevel.critical,
        systemLowPower: false,
        availableMemoryMb: 2048,
      );
      expect(criticalPolicy.effectiveQualityTier, equals(AiQualityTier.fast));
      expect(criticalPolicy.isThrottled, isTrue);
    });

    test('enables 8kHz compact audio and tuned pacing on high-ping networks', () {
      final highPingPolicy = coordinator.evaluate(
        settings: AppSettings.defaults().copyWith(qualityTier: AiQualityTier.balanced),
        thermalLevel: ThermalLevel.nominal,
        systemLowPower: false,
        availableMemoryMb: 2048,
        rollingLatencyMs: 2800,
        isOnCellular: true,
      );
      expect(highPingPolicy.useCompactAudio8k, isTrue);
      expect(highPingPolicy.chunkDurationMs, greaterThanOrEqualTo(1050));
      expect(highPingPolicy.minInferenceIntervalMs, greaterThanOrEqualTo(750));
    });
  });

  group('ErrorRecoveryCoordinator', () {
    test('produces bilingual non-technical messages and redacts secrets', () {
      final logger = SecureLogger();
      final recovery = ErrorRecoveryCoordinator(logger: logger);

      final faRecord = recovery.fromException(
        const AiProviderException(
          category: MatnbebinErrorCategory.apiAuth,
          message: 'Failed with Bearer sk-secret-123456789012',
        ),
        isPersian: true,
      );
      expect(faRecord.title, isNotEmpty);
      expect(faRecord.isRecoverable, isTrue);
      expect(faRecord.technicalDetail, isNot(contains('sk-secret-123456789012')));

      for (final cat in MatnbebinErrorCategory.values) {
        final rec = recovery.buildRecord(category: cat, isPersian: false);
        expect(rec.title, isNotEmpty);
        expect(rec.message, isNotEmpty);
        expect(rec.suggestedAction, isNotEmpty);
      }
    });
  });
}
