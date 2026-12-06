import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../application/subtitle_session_controller.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Minimal, high-clarity Home hub covering Section 8.4 controls without clutter.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _consentDialogOpen = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(subtitleSessionProvider.notifier).controller.initialize(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final session = ref.watch(subtitleSessionProvider);
    final ctrl = ref.read(subtitleSessionProvider.notifier).controller;

    // Show Cloud audio consent modal declaratively when pending.
    if (session.cloudConsentPending && !_consentDialogOpen) {
      _consentDialogOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          _consentDialogOpen = false;
          return;
        }
        _showCloudConsentDialog(context, l10n, settings, ctrl);
      });
    }

    final statusPill = _mapEngineStatus(l10n, session.engineState);
    final targetLang = SupportedLanguages.byCode(settings.targetLanguageCode);
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const MatnbebinLogo(size: 24),
            const SizedBox(width: 10),
            Text(l10n.appName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.navStatus,
            onPressed: () => context.push(MatnbebinRouter.status),
            icon: const Icon(Icons.monitor_heart_outlined),
          ),
          IconButton(
            tooltip: l10n.navSettings,
            onPressed: () => context.push(MatnbebinRouter.settings),
            icon: const Icon(Icons.tune_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. Subtitle Status Card + Live Preview Feed
            MatnbebinCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.homeLivePreviewLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      StatusPill(label: statusPill.label, tone: statusPill.tone),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (session.currentCue != null)
                    SubtitlePreviewBox(
                      style: settings.subtitleStyle,
                      outputMode: settings.outputMode,
                      originalText: session.currentCue!.originalText,
                      translatedText: session.currentCue!.translatedText,
                      sourceLanguageCode:
                          session.currentCue!.detectedLanguageCode,
                      targetLanguageCode: settings.targetLanguageCode,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        l10n.homeNoActiveSubtitles,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (session.detectedLanguageCode != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      l10n.homeDetectedLangLabel(
                        SupportedLanguages.byCode(session.detectedLanguageCode!)
                            .nativeName,
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (settings.activationMode ==
                      ActivationMode.autoSupportedApps) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.play_circle_outline,
                          size: 15,
                          color: MatnbebinColors.orangeAccent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.homeAutoStartBanner,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Optional contextual banners (Low-confidence language, Cellular switch, App-Switch)
            if (session.needsLanguageConfirmation) ...[
              const SizedBox(height: 12),
              _LowConfidenceLanguageBanner(
                confidencePct: (session.languageConfidence * 100).round(),
                onSelectLanguage: (code) => ctrl.confirmSpokenLanguage(code),
              ),
            ],
            if (session.cellularWarningPending) ...[
              const SizedBox(height: 12),
              MatnbebinCard(
                borderColor: MatnbebinColors.statusProcessing,
                child: Row(
                  children: [
                    const Icon(
                      Icons.signal_cellular_alt,
                      color: MatnbebinColors.statusProcessing,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.errorCellularSwitchMsg,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: ctrl.stopSession,
                      child: Text(l10n.actionStop),
                    ),
                    TextButton(
                      onPressed: ctrl.dismissCellularWarning,
                      child: Text(l10n.actionContinue),
                    ),
                  ],
                ),
              ),
            ],
            if (session.pendingAppSwitchPackage != null) ...[
              const SizedBox(height: 12),
              MatnbebinCard(
                borderColor: MatnbebinColors.orangeAccent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${session.pendingAppSwitchLabel ?? ''}: ${l10n.appSwitchPrompt}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: () => ctrl.respondToAppSwitch('accept'),
                          child: Text(l10n.appSwitchYesContinue),
                        ),
                        OutlinedButton(
                          onPressed: () => ctrl.respondToAppSwitch('decline'),
                          child: Text(l10n.appSwitchNo),
                        ),
                        TextButton(
                          onPressed: () => ctrl.respondToAppSwitch('turnOffAll'),
                          child: Text(l10n.appSwitchTurnOffAll),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // 2. Primary ON / OFF Control + Pause/Resume
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (session.isRunning) {
                        ctrl.stopSession();
                      } else {
                        ctrl.startSession();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: session.isRunning
                          ? MatnbebinColors.statusError
                          : MatnbebinColors.orangeAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    icon: Icon(
                      session.isRunning ? Icons.stop : Icons.subtitles,
                    ),
                    label: Text(
                      session.isRunning
                          ? l10n.homeStopSubtitles
                          : l10n.homeStartSubtitles,
                    ),
                  ),
                ),
                if (session.isRunning) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        if (session.engineState == SubtitleEngineState.paused) {
                          ctrl.resumeSession();
                        } else {
                          ctrl.pauseSession();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      icon: Icon(
                        session.engineState == SubtitleEngineState.paused
                            ? Icons.play_arrow
                            : Icons.pause,
                      ),
                      label: Text(
                        session.engineState == SubtitleEngineState.paused
                            ? l10n.homeResumeSubtitles
                            : l10n.homePauseSubtitles,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            // Honest iOS platform controls (ReplayKit Broadcast & Picture-in-Picture)
            if (isIos) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          ref.read(platformBridgeProvider).showIosBroadcastPicker(),
                      icon: const Icon(Icons.cast_outlined, size: 18),
                      label: Text(l10n.homeIosStartBroadcastBtn),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => ref
                          .read(platformBridgeProvider)
                          .startIosPipSubtitles(
                            settings.subtitleStyle,
                            isRtl: targetLang.isRtl,
                          ),
                      icon: const Icon(Icons.picture_in_picture_alt, size: 18),
                      label: Text(l10n.homeIosStartPipBtn),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 18),

            // 3. Compact Quick Grid (Target Lang, AI Mode, Appearance, Permissions, Connection, Advanced)
            Row(
              children: [
                Expanded(
                  child: _QuickInfoCard(
                    icon: Icons.translate,
                    label: l10n.homeTargetLanguage,
                    value: '${targetLang.nativeName} (${targetLang.code.toUpperCase()})',
                    onTap: () => context.push(MatnbebinRouter.languages),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickInfoCard(
                    icon: Icons.memory,
                    label: l10n.homeAiMode,
                    value: settings.aiMode == AiProcessingMode.cloud
                        ? l10n.aiModeCloud
                        : l10n.aiModeOnDevice,
                    onTap: () => context.push(MatnbebinRouter.aiSettings),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuickInfoCard(
                    icon: Icons.text_fields,
                    label: l10n.homeAppearanceShortcut,
                    value: '${settings.subtitleStyle.fontSize.round()}px • ${settings.subtitleStyle.maxLines}L',
                    onTap: () => context.push(MatnbebinRouter.appearance),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickInfoCard(
                    icon: Icons.verified_user_outlined,
                    label: l10n.homePermissionsSummary,
                    value: (session.permissions?.hasMinimumMicPermissions ?? false)
                        ? l10n.homePermissionsOk
                        : l10n.homePermissionsAttention,
                    onTap: () => context.push(MatnbebinRouter.compatibility),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuickInfoCard(
                    icon: session.isOffline
                        ? Icons.wifi_off
                        : Icons.wifi,
                    label: l10n.homeConnectionSummary,
                    value: session.isOffline
                        ? l10n.statusOffline
                        : l10n.statusConnected,
                    onTap: () => context.push(MatnbebinRouter.status),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickInfoCard(
                    icon: Icons.settings_outlined,
                    label: l10n.homeAdvancedSettings,
                    value: l10n.screenSettingsTitle,
                    onTap: () => context.push(MatnbebinRouter.settings),
                  ),
                ),
              ],
            ),

            if (session.errors.isNotEmpty) ...[
              const SizedBox(height: 12),
              MatnbebinCard(
                borderColor: MatnbebinColors.statusError.withValues(alpha: 0.6),
                onTap: () => context.push(MatnbebinRouter.errors),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: MatnbebinColors.statusError,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.errors.first.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            session.errors.first.message,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (session.errors.first.category ==
                              MatnbebinErrorCategory.volumeMuted) ...[
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: () async {
                                await ref
                                    .read(platformBridgeProvider)
                                    .setMinimumMediaVolume();
                                ctrl.clearErrors();
                              },
                              child: Text(l10n.actionSetMinVolume),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  ({String label, StatusTone tone}) _mapEngineStatus(
    AppLocalizations l10n,
    SubtitleEngineState state,
  ) {
    return switch (state) {
      SubtitleEngineState.stopped =>
        (label: l10n.statusReady, tone: StatusTone.ready),
      SubtitleEngineState.starting ||
      SubtitleEngineState.listening =>
        (label: l10n.statusListening, tone: StatusTone.ready),
      SubtitleEngineState.processing =>
        (label: l10n.statusProcessing, tone: StatusTone.processing),
      SubtitleEngineState.paused =>
        (label: l10n.statusPaused, tone: StatusTone.warning),
      SubtitleEngineState.warning =>
        (label: l10n.statusWarning, tone: StatusTone.warning),
      SubtitleEngineState.error =>
        (label: l10n.statusError, tone: StatusTone.error),
    };
  }

  void _showCloudConsentDialog(
    BuildContext context,
    AppLocalizations l10n,
    AppSettings settings,
    SubtitleSessionController ctrl,
  ) {
    final configs = ref.read(providerConfigsProvider).value;
    final providerName =
        configs?[settings.activeSpeechProvider]?.displayName ?? 'Cloud AI';
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.consentModalTitle),
        content: Text(l10n.consentModalBody(providerName)),
        actions: [
          TextButton(
            onPressed: () {
              _consentDialogOpen = false;
              Navigator.of(dialogCtx).pop();
              ctrl.declineCloudConsentAndUseOnDevice();
            },
            child: Text(l10n.consentUseOnDevice),
          ),
          ElevatedButton(
            onPressed: () {
              _consentDialogOpen = false;
              Navigator.of(dialogCtx).pop();
              ctrl.acceptCloudConsentAndStart();
            },
            child: Text(l10n.consentAccept),
          ),
        ],
      ),
    ).whenComplete(() => _consentDialogOpen = false);
  }
}

class _QuickInfoCard extends StatelessWidget {
  const _QuickInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MatnbebinCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: MatnbebinColors.orangeAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _LowConfidenceLanguageBanner extends StatelessWidget {
  const _LowConfidenceLanguageBanner({
    required this.confidencePct,
    required this.onSelectLanguage,
  });

  final int confidencePct;
  final ValueChanged<String> onSelectLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MatnbebinCard(
      borderColor: MatnbebinColors.statusProcessing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.langConfirmTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.langConfirmBody(confidencePct),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: ['en', 'fa', 'ar', 'tr', 'es', 'fr']
                .map(
                  (code) => OutlinedButton(
                    onPressed: () => onSelectLanguage(code),
                    child: Text(SupportedLanguages.byCode(code).nativeName),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
