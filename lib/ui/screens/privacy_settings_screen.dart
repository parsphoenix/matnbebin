import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/matnbebin_widgets.dart';

/// Privacy-by-Design controls: Cloud consent gate, optional transcript history
/// (off by default), data wipe actions, and clear data-handling disclosure.
class PrivacySettingsScreen extends ConsumerWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final notifier = ref.read(appSettingsProvider.notifier);
    final configs = ref.watch(providerConfigsProvider).value ??
        ProviderConfig.defaultCatalog();
    final activeProviderName =
        configs[settings.activeSpeechProvider]?.displayName ?? 'Cloud AI';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenPrivacyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.privacyCloudConsentTitle),
                  subtitle: Text(
                    l10n.privacyCloudConsentDesc(activeProviderName),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: settings.cloudAudioConsentAccepted,
                  onChanged: (v) => notifier.updateSettings(
                    (s) => s.copyWith(cloudAudioConsentAccepted: v),
                  ),
                ),
                if (settings.aiMode == AiProcessingMode.cloud)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton(
                      onPressed: () => notifier.updateSettings(
                        (s) => s.copyWith(
                          aiMode: AiProcessingMode.onDevice,
                          cloudAudioConsentAccepted: false,
                          activeSpeechProvider: ProviderType.onDeviceNative,
                          activeTranslationProvider: ProviderType.mlKitOffline,
                        ),
                      ),
                      child: Text(l10n.privacyDisableCloud),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.privacyTranscriptSaving),
                  subtitle: Text(
                    l10n.privacyTranscriptOffByDefault,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: settings.transcriptSavingEnabled,
                  onChanged: (v) => notifier.updateSettings(
                    (s) => s.copyWith(transcriptSavingEnabled: v),
                  ),
                ),
                if (settings.transcriptSavingEnabled) ...[
                  const Divider(),
                  const SizedBox(height: 10),
                  Text(
                    l10n.privacySaveMode,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<TranscriptSaveMode>(
                    segments: [
                      ButtonSegment(
                        value: TranscriptSaveMode.original,
                        label: Text(l10n.privacySaveOriginal),
                      ),
                      ButtonSegment(
                        value: TranscriptSaveMode.translated,
                        label: Text(l10n.privacySaveTranslated),
                      ),
                      ButtonSegment(
                        value: TranscriptSaveMode.both,
                        label: Text(l10n.privacySaveBoth),
                      ),
                    ],
                    selected: {settings.transcriptSaveMode},
                    onSelectionChanged: (sel) => notifier.updateSettings(
                      (s) => s.copyWith(transcriptSaveMode: sel.first),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    ref.read(secureLoggerProvider).clear();
                    ref.read(subtitleSessionProvider.notifier).controller.clearErrors();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.privacyClearTemp)),
                    );
                  },
                  child: Text(l10n.privacyClearTemp),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await ref.read(transcriptRepositoryProvider).clearAll();
                    ref.invalidate(transcriptHistoryProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.privacyClearHistory)),
                      );
                    }
                  },
                  child: Text(l10n.privacyClearHistory),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.privacyPolicySummaryTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.privacyPolicySummaryBody,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
