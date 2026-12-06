import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Modular AI Provider Manager with Keystore/Keychain storage, endpoint/model
/// configuration, live connection probe, and Phase 2 Managed Gateway readiness.
class ProviderManagementScreen extends ConsumerStatefulWidget {
  const ProviderManagementScreen({super.key});

  @override
  ConsumerState<ProviderManagementScreen> createState() =>
      _ProviderManagementScreenState();
}

class _ProviderManagementScreenState
    extends ConsumerState<ProviderManagementScreen> {
  ProviderType _selectedProvider = ProviderType.gemini;
  final TextEditingController _keyController = TextEditingController();
  final TextEditingController _endpointController = TextEditingController();
  final TextEditingController _speechModelController = TextEditingController();
  final TextEditingController _transModelController = TextEditingController();

  bool _testing = false;
  ProviderTestResult? _lastTestResult;
  ProviderType? _hydratedType;

  @override
  void dispose() {
    _keyController.dispose();
    _endpointController.dispose();
    _speechModelController.dispose();
    _transModelController.dispose();
    super.dispose();
  }

  void _syncControllers(ProviderConfig cfg) {
    if (_hydratedType == cfg.type) return;
    _hydratedType = cfg.type;
    _endpointController.text = cfg.endpointUrl;
    _speechModelController.text = cfg.speechModel;
    _transModelController.text = cfg.translationModel;
    _keyController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final configsMap = ref.watch(providerConfigsProvider).value ??
        ProviderConfig.defaultCatalog();
    final activeCfg = configsMap[_selectedProvider]!;
    _syncControllers(activeCfg);

    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final providerNotifier = ref.read(providerConfigsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenProvidersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionLabel(l10n.providersActiveSpeech),
          MatnbebinCard(
            child: DropdownButtonFormField<ProviderType>(
              initialValue: settings.activeSpeechProvider,
              decoration: const InputDecoration(border: InputBorder.none),
              items: configsMap.values
                  .where((c) => c.supportsSpeech)
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.type,
                      child: Text(c.displayName),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  settingsNotifier.updateSettings(
                    (s) => s.copyWith(activeSpeechProvider: v),
                  );
                  setState(() => _selectedProvider = v);
                }
              },
            ),
          ),
          const SizedBox(height: 12),

          SectionLabel(l10n.providersActiveTranslation),
          MatnbebinCard(
            child: DropdownButtonFormField<ProviderType>(
              initialValue: settings.activeTranslationProvider,
              decoration: const InputDecoration(border: InputBorder.none),
              items: configsMap.values
                  .where((c) => c.supportsTranslation)
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.type,
                      child: Text(c.displayName),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  settingsNotifier.updateSettings(
                    (s) => s.copyWith(activeTranslationProvider: v),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(activeCfg.displayName),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: configsMap.values.map((cfg) {
              return ChoiceChip(
                label: Text(cfg.displayName),
                selected: cfg.type == _selectedProvider,
                onSelected: (_) {
                  setState(() {
                    _selectedProvider = cfg.type;
                    _lastTestResult = null;
                    _hydratedType = null;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      activeCfg.displayName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    StatusPill(
                      label: activeCfg.isConnected
                          ? l10n.statusConnected
                          : l10n.statusDisconnected,
                      tone: activeCfg.isConnected
                          ? StatusTone.ready
                          : StatusTone.neutral,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (activeCfg.authMode != ProviderAuthMode.onDevice) ...[
                  if (activeCfg.type == ProviderType.gemini) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => ref
                                .read(platformBridgeProvider)
                                .openExternalUrl(
                                  'https://aistudio.google.com/apikey',
                                ),
                            icon: const Icon(Icons.open_in_new, size: 17),
                            label: Text(l10n.onboardingGeminiGetKeyBtn),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.onboardingGeminiCopyLinkBtn,
                          onPressed: () async {
                            await Clipboard.setData(
                              const ClipboardData(
                                text: 'https://aistudio.google.com/apikey',
                              ),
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
                    const SizedBox(height: 10),
                  ],
                  if (activeCfg.hasApiKey)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: MatnbebinColors.statusReady,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.providersApiKeyStored,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await providerNotifier.removeApiKey(activeCfg.type);
                              _keyController.clear();
                            },
                            child: Text(l10n.providersRemoveKey),
                          ),
                        ],
                      ),
                    ),
                  TextField(
                    controller: _keyController,
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.providersApiKeyLabel,
                      hintText: l10n.providersApiKeyHint,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _endpointController,
                    decoration: InputDecoration(
                      labelText: l10n.providersEndpointLabel,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                if (activeCfg.supportsSpeech) ...[
                  TextField(
                    controller: _speechModelController,
                    decoration: InputDecoration(
                      labelText: '${l10n.providersModelLabel} (STT)',
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (activeCfg.supportsTranslation) ...[
                  TextField(
                    controller: _transModelController,
                    decoration: InputDecoration(
                      labelText: '${l10n.providersModelLabel} (Translation)',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final updated = activeCfg.copyWith(
                            endpointUrl: _endpointController.text.trim(),
                            speechModel: _speechModelController.text.trim(),
                            translationModel: _transModelController.text.trim(),
                          );
                          await providerNotifier.updateConfig(updated);
                          if (_keyController.text.trim().isNotEmpty) {
                            await providerNotifier.saveApiKey(
                              activeCfg.type,
                              _keyController.text,
                            );
                            _keyController.clear();
                          }
                        },
                        child: Text(l10n.actionSave),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _testing
                            ? null
                            : () async {
                                setState(() => _testing = true);
                                final updated = activeCfg.copyWith(
                                  endpointUrl: _endpointController.text.trim(),
                                  speechModel:
                                      _speechModelController.text.trim(),
                                  translationModel:
                                      _transModelController.text.trim(),
                                );
                                await providerNotifier.updateConfig(updated);
                                if (_keyController.text.trim().isNotEmpty) {
                                  await providerNotifier.saveApiKey(
                                    activeCfg.type,
                                    _keyController.text,
                                  );
                                  _keyController.clear();
                                }
                                final res = await providerNotifier
                                    .testConnection(activeCfg.type);
                                if (mounted) {
                                  setState(() {
                                    _testing = false;
                                    _lastTestResult = res;
                                  });
                                }
                              },
                        child: _testing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(l10n.actionTestConnection),
                      ),
                    ),
                  ],
                ),

                if (_lastTestResult != null) ...[
                  const SizedBox(height: 10),
                  StatusPill(
                    label: _lastTestResult!.success
                        ? l10n.providersTestSuccess(_lastTestResult!.latencyMs)
                        : l10n.providersTestFailed(
                            _lastTestResult!.errorMessage ?? 'Error',
                          ),
                    tone: _lastTestResult!.success
                        ? StatusTone.ready
                        : StatusTone.error,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),
          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.providersManagedGatewayTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.providersManagedGatewayDesc,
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
