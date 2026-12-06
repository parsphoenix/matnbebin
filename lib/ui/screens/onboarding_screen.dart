import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../application/subtitle_session_controller.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Nine-step guided onboarding including Gemini API key setup, transparent
/// permission explanations, and zero-crash resilience if permissions decline.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 9;
  static const String _geminiApiKeyUrl = 'https://aistudio.google.com/apikey';

  final TextEditingController _geminiKeyController = TextEditingController();
  int _step = 0;
  bool _obscureGeminiKey = true;
  bool _testingGemini = false;
  ProviderTestResult? _geminiTestResult;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(subtitleSessionProvider.notifier)
          .controller
          .refreshCapabilitiesAndPermissions(),
    );
  }

  @override
  void dispose() {
    _geminiKeyController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await ref.read(appSettingsProvider.notifier).updateSettings(
          (s) => s.copyWith(onboardingCompleted: true),
        );
    if (mounted) {
      context.go(MatnbebinRouter.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final session = ref.watch(subtitleSessionProvider);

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
          TextButton(
            onPressed: _finishOnboarding,
            child: Text(l10n.actionSkip),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.onboardingStepOf(_step + 1, _totalSteps),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    '${((_step + 1) / _totalSteps * 100).round()}%',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: MatnbebinColors.orangeAccent,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (_step + 1) / _totalSteps,
                minHeight: 3,
                color: MatnbebinColors.orangeAccent,
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: _buildStepBody(context, l10n, settings, session),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: Text(l10n.actionBack),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_step < _totalSteps - 1) {
                          setState(() => _step++);
                        } else {
                          _finishOnboarding();
                        }
                      },
                      child: Text(
                        _step < _totalSteps - 1
                            ? l10n.actionContinue
                            : l10n.actionDone,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody(
    BuildContext context,
    AppLocalizations l10n,
    AppSettings settings,
    SubtitleSessionState session,
  ) {
    final notifier = ref.read(appSettingsProvider.notifier);
    final bridge = ref.read(platformBridgeProvider);
    final ctrl = ref.read(subtitleSessionProvider.notifier).controller;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;

    return switch (_step) {
      0 => _StepShell(
          title: l10n.onboardingWelcomeTitle,
          description: l10n.onboardingWelcomeDesc,
          child: const MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MatnbebinLogo(size: 36),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Matnbebin',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      1 => _StepShell(
          title: l10n.onboardingUiLangTitle,
          description: l10n.onboardingUiLangDesc,
          child: Column(
            children: [
              _SelectionTile(
                title: l10n.themeAuto,
                selected: settings.uiLanguage == AppLanguage.system,
                onTap: () => notifier.updateSettings(
                  (s) => s.copyWith(uiLanguage: AppLanguage.system),
                ),
              ),
              const SizedBox(height: 8),
              _SelectionTile(
                title: 'English',
                selected: settings.uiLanguage == AppLanguage.en,
                onTap: () => notifier.updateSettings(
                  (s) => s.copyWith(uiLanguage: AppLanguage.en),
                ),
              ),
              const SizedBox(height: 8),
              _SelectionTile(
                title: 'فارسی',
                selected: settings.uiLanguage == AppLanguage.fa,
                onTap: () => notifier.updateSettings(
                  (s) => s.copyWith(uiLanguage: AppLanguage.fa),
                ),
              ),
            ],
          ),
        ),
      2 => _StepShell(
          title: l10n.onboardingTargetLangTitle,
          description: l10n.onboardingTargetLangDesc,
          child: Column(
            children: SupportedLanguages.all
                .where((lang) => lang.isCommon)
                .map(
                  (lang) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SelectionTile(
                      title: '${lang.nativeName} (${lang.englishName})',
                      selected: settings.targetLanguageCode == lang.code,
                      onTap: () => notifier.updateSettings(
                        (s) => s.copyWith(targetLanguageCode: lang.code),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      3 => _StepShell(
          title: l10n.onboardingAiModeTitle,
          description: l10n.onboardingAiModeDesc,
          child: Column(
            children: [
              _SelectionTile(
                title: l10n.aiModeCloud,
                selected: settings.aiMode == AiProcessingMode.cloud,
                onTap: () => notifier.updateSettings(
                  (s) => s.copyWith(
                    aiMode: AiProcessingMode.cloud,
                    activeSpeechProvider: ProviderType.gemini,
                    activeTranslationProvider: ProviderType.gemini,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _SelectionTile(
                title: l10n.aiModeOnDevice,
                selected: settings.aiMode == AiProcessingMode.onDevice,
                onTap: () => notifier.updateSettings(
                  (s) => s.copyWith(
                    aiMode: AiProcessingMode.onDevice,
                    activeSpeechProvider: ProviderType.onDeviceNative,
                    activeTranslationProvider: ProviderType.mlKitOffline,
                  ),
                ),
              ),
            ],
          ),
        ),
      4 => _buildGeminiSetupStep(context, l10n, settings, bridge),
      5 => _StepShell(
          title: l10n.onboardingPermissionsIntroTitle,
          description: l10n.onboardingPermissionsIntroDesc,
          child: MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ${l10n.compatMic}', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 8),
                if (!isIos) ...[
                  Text('• ${l10n.compatOverlay}', style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Text('• ${l10n.compatNotifications}', style: Theme.of(context).textTheme.bodyMedium),
                ] else
                  Text('• ${l10n.compatSpeech}', style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ),
      6 => _StepShell(
          title: l10n.onboardingPermissionsRequestTitle,
          description: l10n.onboardingPermissionsRequestDesc,
          child: Column(
            children: [
              _PermissionActionCard(
                title: l10n.compatMic,
                granted: session.permissions?.microphoneGranted == true,
                grantLabel: l10n.actionGrantPermission,
                readyLabel: l10n.statusReady,
                onGrant: () async {
                  await bridge.requestMicrophonePermission();
                  await ctrl.refreshCapabilitiesAndPermissions();
                },
              ),
              const SizedBox(height: 10),
              if (!isIos) ...[
                _PermissionActionCard(
                  title: l10n.compatOverlay,
                  granted: session.permissions?.overlayGranted == true,
                  grantLabel: l10n.actionGrantPermission,
                  readyLabel: l10n.statusReady,
                  onGrant: () async {
                    await bridge.requestOverlayPermission();
                    await ctrl.refreshCapabilitiesAndPermissions();
                  },
                ),
                const SizedBox(height: 10),
                _PermissionActionCard(
                  title: l10n.compatNotifications,
                  granted: session.permissions?.notificationGranted == true,
                  grantLabel: l10n.actionGrantPermission,
                  readyLabel: l10n.statusReady,
                  onGrant: () async {
                    await bridge.requestNotificationPermission();
                    await ctrl.refreshCapabilitiesAndPermissions();
                  },
                ),
              ],
            ],
          ),
        ),
      7 => _StepShell(
          title: l10n.onboardingCompatibilityTitle,
          description: l10n.onboardingCompatibilityDesc,
          child: MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.capabilities?.osVersionLabel ??
                      (isIos ? 'iOS' : 'Android'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  session.capabilities?.limitationSummary ??
                      (isIos
                          ? l10n.compatIosLimitationBody
                          : l10n.compatAndroidPlaybackDesc),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      _ => _StepShell(
          title: l10n.onboardingGuideTitle,
          description:
              isIos ? l10n.onboardingGuideDescIos : l10n.onboardingGuideDescAndroid,
          child: MatnbebinCard(
            borderColor: MatnbebinColors.orangeAccent.withValues(alpha: 0.5),
            child: Row(
              children: [
                const Icon(
                  Icons.subtitles_outlined,
                  color: MatnbebinColors.orangeAccent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isIos
                        ? l10n.compatIosLimitationBody
                        : l10n.compatAndroidPlaybackDesc,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
    };
  }

  Widget _buildGeminiSetupStep(
    BuildContext context,
    AppLocalizations l10n,
    AppSettings settings,
    dynamic bridge,
  ) {
    final providerNotifier = ref.read(providerConfigsProvider.notifier);
    final configs = ref.watch(providerConfigsProvider).value ??
        ProviderConfig.defaultCatalog();
    final geminiCfg = configs[ProviderType.gemini]!;

    return _StepShell(
      title: l10n.onboardingGeminiTitle,
      description: l10n.onboardingGeminiDesc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (settings.aiMode == AiProcessingMode.onDevice) ...[
            MatnbebinCard(
              borderColor: MatnbebinColors.orangeAccent.withValues(alpha: 0.4),
              child: Text(
                l10n.onboardingGeminiOnDeviceNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
          ],
          MatnbebinCard(
            borderColor: MatnbebinColors.orangeAccent.withValues(alpha: 0.5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.key_outlined,
                      size: 18,
                      color: MatnbebinColors.orangeAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SelectableText(
                        _geminiApiKeyUrl,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: MatnbebinColors.orangeAccent,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.onboardingGeminiCopyLinkBtn,
                      onPressed: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: _geminiApiKeyUrl),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.onboardingGeminiUrlCopied),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_outlined, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => bridge.openExternalUrl(_geminiApiKeyUrl),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(l10n.onboardingGeminiGetKeyBtn),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (geminiCfg.hasApiKey)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: StatusPill(
                      label: l10n.providersApiKeyStored,
                      tone: StatusTone.ready,
                    ),
                  ),
                TextField(
                  controller: _geminiKeyController,
                  obscureText: _obscureGeminiKey,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.providersApiKeyLabel,
                    hintText: l10n.providersApiKeyHint,
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _obscureGeminiKey = !_obscureGeminiKey,
                      ),
                      icon: Icon(
                        _obscureGeminiKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _testingGemini
                      ? null
                      : () async {
                          final trimmed = _geminiKeyController.text.trim();
                          setState(() {
                            _testingGemini = true;
                            _geminiTestResult = null;
                          });
                          if (trimmed.isNotEmpty) {
                            await providerNotifier.saveApiKey(
                              ProviderType.gemini,
                              trimmed,
                            );
                            _geminiKeyController.clear();
                          }
                          final res = await providerNotifier.testConnection(
                            ProviderType.gemini,
                          );
                          if (mounted) {
                            setState(() {
                              _testingGemini = false;
                              _geminiTestResult = res;
                            });
                          }
                        },
                  child: _testingGemini
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.onboardingGeminiSaveAndTest),
                ),
                if (_geminiTestResult != null) ...[
                  const SizedBox(height: 10),
                  StatusPill(
                    label: _geminiTestResult!.success
                        ? l10n.providersTestSuccess(_geminiTestResult!.latencyMs)
                        : l10n.providersTestFailed(
                            _geminiTestResult!.errorMessage ?? 'Error',
                          ),
                    tone: _geminiTestResult!.success
                        ? StatusTone.ready
                        : StatusTone.error,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepShell extends StatelessWidget {
  const _StepShell({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(description, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 20),
        child,
      ],
    );
  }
}

class _SelectionTile extends StatelessWidget {
  const _SelectionTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MatnbebinCard(
      onTap: onTap,
      borderColor: selected ? MatnbebinColors.orangeAccent : null,
      child: Row(
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected
                ? MatnbebinColors.orangeAccent
                : Theme.of(context).textTheme.bodySmall?.color,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionActionCard extends StatelessWidget {
  const _PermissionActionCard({
    required this.title,
    required this.granted,
    required this.grantLabel,
    required this.readyLabel,
    required this.onGrant,
  });

  final String title;
  final bool granted;
  final String grantLabel;
  final String readyLabel;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    return MatnbebinCard(
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (granted)
            StatusPill(label: readyLabel, tone: StatusTone.ready)
          else
            OutlinedButton(onPressed: onGrant, child: Text(grantLabel)),
        ],
      ),
    );
  }
}
