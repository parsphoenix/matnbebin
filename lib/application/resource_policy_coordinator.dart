import '../domain/entities/app_settings.dart';
import '../domain/entities/enums.dart';

/// Adaptive runtime parameters computed from quality tier, network RTT,
/// battery, and thermals.
class EffectiveProcessingPolicy {
  const EffectiveProcessingPolicy({
    required this.effectiveQualityTier,
    required this.chunkDurationMs,
    required this.silencePauseThresholdMs,
    required this.minInferenceIntervalMs,
    required this.isThrottled,
    required this.useCompactAudio8k,
  });

  final AiQualityTier effectiveQualityTier;
  final int chunkDurationMs;
  final int silencePauseThresholdMs;
  final int minInferenceIntervalMs;
  final bool isThrottled;
  final bool useCompactAudio8k;
}

/// Evaluates device hardware, battery saver, thermal status, and network RTT
/// to keep REST/SSE fallback and translation pipelines responsive on fast
/// or high-ping connections.
class ResourcePolicyCoordinator {
  const ResourcePolicyCoordinator();

  /// Computes effective pipeline pacing given settings, device telemetry, and RTT.
  EffectiveProcessingPolicy evaluate({
    required AppSettings settings,
    required ThermalLevel thermalLevel,
    required bool systemLowPower,
    required int availableMemoryMb,
    int rollingLatencyMs = 0,
    bool isOnCellular = false,
  }) {
    var tier = settings.qualityTier;
    var throttled = false;

    final highPing = rollingLatencyMs >= 1100;

    if (thermalLevel == ThermalLevel.critical ||
        (availableMemoryMb > 0 && availableMemoryMb < 350)) {
      tier = AiQualityTier.fast;
      throttled = true;
    } else if (thermalLevel == ThermalLevel.serious ||
        settings.batterySaver ||
        systemLowPower ||
        rollingLatencyMs >= 2200) {
      if (tier == AiQualityTier.accurate) {
        tier = AiQualityTier.balanced;
      } else if (thermalLevel == ThermalLevel.serious) {
        tier = AiQualityTier.fast;
      }
      throttled = true;
    }

    final useCompactAudio8k = highPing ||
        settings.batterySaver ||
        (isOnCellular && tier != AiQualityTier.accurate);

    final chunkMs = switch (tier) {
      AiQualityTier.fast => highPing ? 850 : 650,
      AiQualityTier.balanced => highPing ? 1050 : 800,
      AiQualityTier.accurate => highPing ? 1350 : 1100,
    };

    final minIntervalMs = switch (tier) {
      AiQualityTier.fast => highPing ? 600 : 420,
      AiQualityTier.balanced => highPing ? 750 : 550,
      AiQualityTier.accurate => highPing ? 950 : 750,
    };

    return EffectiveProcessingPolicy(
      effectiveQualityTier: tier,
      chunkDurationMs: chunkMs,
      silencePauseThresholdMs: 280,
      minInferenceIntervalMs: minIntervalMs,
      isThrottled: throttled,
      useCompactAudio8k: useCompactAudio8k,
    );
  }
}
