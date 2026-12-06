import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Configures Cloud vs On-Device mode, Quality tier, Translation style,
/// profanity preference, and offline ML Kit pack downloads.
class AiSettingsScreen extends ConsumerStatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  ConsumerState<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends ConsumerState<AiSettingsScreen> {
  bool _downloadingPacks = false;
  String? _packStatus;

  Future<void> _downloadOfflinePacks(AppSettings settings) async {
    setState(() {
      _downloadingPacks = true;
      _packStatus = null;
    });
    try {
      final src = settings.speechSourceLanguage == 'auto'
          ? 'en'
          : settings.speechSourceLanguage;
      await ref.read(mlKitTranslationProvider).ensureModelsDownloaded(
            sourceCode: src,
            targetCode: settings.targetLanguageCode,
          );
      if (mounted) {
        setState(() {
          _packStatus = AppLocalizations.of(context).statusReady;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _packStatus = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _downloadingPacks = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final session = ref.watch(subtitleSessionProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    final supportsOnDeviceSpeech =
        session.capabilities?.supportsOnDeviceSpeech ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenAiSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionLabel(l10n.aiProcessingMode),
          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<AiProcessingMode>(
                  segments: [
                    ButtonSegment(
                      value: AiProcessingMode.cloud,
                      label: Text(l10n.aiModeCloud),
                    ),
                    ButtonSegment(
                      value: AiProcessingMode.onDevice,
                      label: Text(l10n.aiModeOnDevice),
                    ),
                  ],
                  selected: {settings.aiMode},
                  onSelectionChanged: (sel) {
                    final mode = sel.first;
                    notifier.updateSettings(
                      (s) => s.copyWith(
                        aiMode: mode,
                        activeSpeechProvider: mode == AiProcessingMode.onDevice
                            ? ProviderType.onDeviceNative
                            : ProviderType.gemini,
                        activeTranslationProvider:
                            mode == AiProcessingMode.onDevice
                                ? ProviderType.mlKitOffline
                                : ProviderType.gemini,
                      ),
                    );
                  },
                ),
                if (settings.aiMode == AiProcessingMode.onDevice &&
                    !supportsOnDeviceSpeech) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color:
                          MatnbebinColors.statusProcessing.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: MatnbebinColors.statusProcessing
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.aiOnDeviceUnsupportedNotice,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => notifier.updateSettings(
                            (s) => s.copyWith(
                              aiMode: AiProcessingMode.cloud,
                              activeSpeechProvider: ProviderType.gemini,
                              activeTranslationProvider: ProviderType.gemini,
                            ),
                          ),
                          child: Text(l10n.aiSwitchToCloud),
                        ),
                      ],
                    ),
                  ),
                ],
                if (settings.aiMode == AiProcessingMode.onDevice) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _downloadingPacks
                        ? null
                        : () => _downloadOfflinePacks(settings),
                    icon: _downloadingPacks
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined, size: 18),
                    label: Text(l10n.aiDownloadMlKitModels),
                  ),
                  if (_packStatus != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _packStatus!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.aiQualityTier),
          MatnbebinCard(
            child: SegmentedButton<AiQualityTier>(
              segments: [
                ButtonSegment(
                  value: AiQualityTier.fast,
                  label: Text(l10n.qualityFast),
                ),
                ButtonSegment(
                  value: AiQualityTier.balanced,
                  label: Text(l10n.qualityBalanced),
                ),
                ButtonSegment(
                  value: AiQualityTier.accurate,
                  label: Text(l10n.qualityAccurate),
                ),
              ],
              selected: {settings.qualityTier},
              onSelectionChanged: (sel) => notifier.updateSettings(
                (s) => s.copyWith(qualityTier: sel.first),
              ),
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.aiTranslationStyle),
          MatnbebinCard(
            child: DropdownButtonFormField<TranslationStyle>(
              initialValue: settings.translationStyle,
              decoration: const InputDecoration(border: InputBorder.none),
              items: [
                DropdownMenuItem(
                  value: TranslationStyle.smartNatural,
                  child: Text(l10n.styleSmartNatural),
                ),
                DropdownMenuItem(
                  value: TranslationStyle.natural,
                  child: Text(l10n.styleNatural),
                ),
                DropdownMenuItem(
                  value: TranslationStyle.formal,
                  child: Text(l10n.styleFormal),
                ),
                DropdownMenuItem(
                  value: TranslationStyle.faithful,
                  child: Text(l10n.styleFaithful),
                ),
                DropdownMenuItem(
                  value: TranslationStyle.specialist,
                  child: Text(l10n.styleSpecialist),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  notifier.updateSettings(
                    (s) => s.copyWith(translationStyle: v),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 12),

          MatnbebinCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.aiProfanityFilter),
              subtitle: Text(
                l10n.aiProfanityFilterDesc,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              value: settings.censorProfanity,
              onChanged: (v) => notifier.updateSettings(
                (s) => s.copyWith(censorProfanity: v),
              ),
            ),
          ),
          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: () => context.push(MatnbebinRouter.providers),
            icon: const Icon(Icons.hub_outlined),
            label: Text(l10n.screenProvidersTitle),
          ),
        ],
      ),
    );
  }
}
