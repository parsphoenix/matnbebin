import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/matnbebin_widgets.dart';

/// Accurate live Processing Status screen (Green=Ready, Orange=Processing/Warning,
/// Red=Error) with zero fabricated metrics.
class ProcessingStatusScreen extends ConsumerWidget {
  const ProcessingStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final session = ref.watch(subtitleSessionProvider);
    final configs = ref.watch(providerConfigsProvider).value ??
        ProviderConfig.defaultCatalog();

    final activeCfg = configs[settings.activeSpeechProvider];
    final targetLang = SupportedLanguages.byCode(settings.targetLanguageCode);
    final detectedLang = session.detectedLanguageCode == null
        ? l10n.langAutoDetect
        : SupportedLanguages.byCode(session.detectedLanguageCode!).nativeName;

    final tone = switch (session.engineState) {
      SubtitleEngineState.stopped ||
      SubtitleEngineState.listening =>
        StatusTone.ready,
      SubtitleEngineState.starting ||
      SubtitleEngineState.processing ||
      SubtitleEngineState.paused ||
      SubtitleEngineState.warning =>
        StatusTone.processing,
      SubtitleEngineState.error => StatusTone.error,
    };

    final engineLabel = switch (session.engineState) {
      SubtitleEngineState.stopped => l10n.statusReady,
      SubtitleEngineState.starting ||
      SubtitleEngineState.listening =>
        l10n.statusListening,
      SubtitleEngineState.processing => l10n.statusProcessing,
      SubtitleEngineState.paused => l10n.statusPaused,
      SubtitleEngineState.warning => l10n.statusWarning,
      SubtitleEngineState.error => l10n.statusError,
    };

    final audioMin =
        (session.usageMetrics.totalAudioSeconds / 60.0).toStringAsFixed(1);

    final entitlementText = session.entitlement.isManagedGatewayActive &&
            session.entitlement.remainingMinutes != null
        ? '${session.entitlement.remainingMinutes!.toStringAsFixed(1)} min (${session.entitlement.planId})'
        : (settings.aiMode == AiProcessingMode.onDevice
            ? l10n.statusCreditsOnDevice
            : l10n.statusCreditsByok);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenStatusTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MatnbebinCard(
            child: Column(
              children: [
                _StatusRow(
                  label: l10n.statusSubtitlesState,
                  trailing: StatusPill(label: engineLabel, tone: tone),
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusProcessingState,
                  value: session.isThrottled
                      ? '${settings.aiMode.name} (Throttled)'
                      : (settings.aiMode == AiProcessingMode.cloud
                          ? l10n.aiModeCloud
                          : l10n.aiModeOnDevice),
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusDetectedLanguage,
                  value: detectedLang,
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusTargetLanguage,
                  value: '${targetLang.nativeName} (${targetLang.code})',
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusActiveProvider,
                  value: activeCfg?.displayName ?? settings.activeSpeechProvider.name,
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusNetworkState,
                  trailing: StatusPill(
                    label: session.isOffline
                        ? l10n.statusOffline
                        : (session.isOnCellular
                            ? 'Cellular'
                            : l10n.statusConnected),
                    tone: session.isOffline
                        ? StatusTone.error
                        : (session.isOnCellular
                            ? StatusTone.warning
                            : StatusTone.ready),
                  ),
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusPermissionsState,
                  trailing: StatusPill(
                    label: (session.permissions?.hasMinimumMicPermissions ?? false)
                        ? l10n.homePermissionsOk
                        : l10n.homePermissionsAttention,
                    tone: (session.permissions?.hasMinimumMicPermissions ?? false)
                        ? StatusTone.ready
                        : StatusTone.warning,
                  ),
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusQualityState,
                  value: switch (settings.qualityTier) {
                    AiQualityTier.fast => l10n.qualityFast,
                    AiQualityTier.balanced => l10n.qualityBalanced,
                    AiQualityTier.accurate => l10n.qualityAccurate,
                  },
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusApiUsage,
                  value: l10n.statusUsageSummary(
                    session.usageMetrics.totalRequests,
                    audioMin,
                  ),
                ),
                const Divider(),
                _StatusRow(
                  label: l10n.statusCreditsRemaining,
                  value: entitlementText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    this.value,
    this.trailing,
  });

  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          if (trailing != null)
            trailing!
          else
            Flexible(
              child: Text(
                value ?? '',
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
        ],
      ),
    );
  }
}
