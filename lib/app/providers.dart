import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';

import '../ai_services/pipeline/language_detector_impl.dart';
import '../ai_services/providers/custom_gateway_provider.dart';
import '../ai_services/providers/deepgram_provider.dart';
import '../ai_services/providers/gemini_provider.dart';
import '../ai_services/providers/mlkit_translation_provider.dart';
import '../ai_services/providers/on_device_speech_provider.dart';
import '../ai_services/providers/openai_provider.dart';
import '../ai_services/providers/provider_registry.dart';
import '../application/error_recovery_coordinator.dart';
import '../application/resource_policy_coordinator.dart';
import '../application/subtitle_session_controller.dart';
import '../data/datasources/secure_key_vault.dart';
import '../data/datasources/settings_storage.dart';
import '../data/datasources/transcript_database.dart';
import '../data/repositories/entitlement_repository_impl.dart';
import '../domain/entities/app_settings.dart';
import '../domain/entities/enums.dart';
import '../domain/entities/provider_models.dart';
import '../domain/entities/subtitle_models.dart';
import '../domain/repositories/repositories.dart';
import '../domain/services/ai_contracts.dart';
import '../infrastructure/logging/secure_logger.dart';
import '../infrastructure/monitoring/device_resource_monitor.dart';
import '../infrastructure/network/dio_client_factory.dart';
import '../platform/native_platform_bridge.dart';

final secureLoggerProvider = Provider<SecureLogger>((ref) {
  return SecureLogger();
});

final settingsStorageProvider = Provider<SettingsStorage>((ref) {
  return SettingsStorage();
});

final secretKeyRepositoryProvider = Provider<SecretKeyRepository>((ref) {
  return SecureKeyVault();
});

final transcriptRepositoryProvider = Provider<TranscriptRepository>((ref) {
  return TranscriptDatabase();
});

final dioClientFactoryProvider = Provider<DioClientFactory>((ref) {
  return DioClientFactory(logger: ref.watch(secureLoggerProvider));
});

final dioProvider = Provider<Dio>((ref) {
  return ref.watch(dioClientFactoryProvider).create();
});

final entitlementRepositoryProvider = Provider<EntitlementRepository>((ref) {
  return EntitlementRepositoryImpl(
    secretKeys: ref.watch(secretKeyRepositoryProvider),
    providerConfigs: ref.watch(settingsStorageProvider),
    dio: ref.watch(dioProvider),
  );
});

final deviceResourceMonitorProvider = Provider<DeviceResourceMonitor>((ref) {
  final monitor = DeviceResourceMonitor(logger: ref.watch(secureLoggerProvider));
  ref.onDispose(monitor.dispose);
  return monitor;
});

final platformBridgeProvider = Provider<PlatformBridgeRepository>((ref) {
  final bridge = NativePlatformBridge(logger: ref.watch(secureLoggerProvider));
  ref.onDispose(bridge.dispose);
  return bridge;
});

final mlKitTranslationProvider = Provider<MlKitTranslationProvider>((ref) {
  final provider = MlKitTranslationProvider();
  ref.onDispose(provider.dispose);
  return provider;
});

final languageDetectorProvider = Provider<LanguageDetector>((ref) {
  LanguageIdentifier? identifier;
  try {
    identifier = LanguageIdentifier(confidenceThreshold: 0.45);
    ref.onDispose(identifier.close);
  } catch (_) {
    identifier = null;
  }
  return HybridLanguageDetector(mlKitIdentifier: identifier);
});

final providerRegistryProvider = Provider<ProviderRegistry>((ref) {
  final dio = ref.watch(dioProvider);
  final factory = ref.watch(dioClientFactoryProvider);
  return ProviderRegistry(
    geminiSpeech: GeminiSpeechProvider(dio: dio, clientFactory: factory),
    geminiTranslation:
        GeminiTranslationProvider(dio: dio, clientFactory: factory),
    openAiSpeech: OpenAiSpeechProvider(dio: dio, clientFactory: factory),
    openAiTranslation:
        OpenAiTranslationProvider(dio: dio, clientFactory: factory),
    deepgramSpeech: DeepgramSpeechProvider(dio: dio, clientFactory: factory),
    customGatewaySpeech:
        CustomGatewaySpeechProvider(dio: dio, clientFactory: factory),
    customGatewayTranslation:
        CustomGatewayTranslationProvider(dio: dio, clientFactory: factory),
    onDeviceSpeech: OnDeviceSpeechProvider(
      platformBridge: ref.watch(platformBridgeProvider),
    ),
    mlKitTranslation: ref.watch(mlKitTranslationProvider),
  );
});

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);

class AppSettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    return ref.read(settingsStorageProvider).loadSettings();
  }

  Future<void> updateSettings(AppSettings Function(AppSettings current) fn) async {
    final current = state.value ?? AppSettings.defaults();
    final next = fn(current);
    state = AsyncData(next);
    await ref.read(settingsStorageProvider).saveSettings(next);
  }

  Future<void> resetToDefaults() async {
    final reset = await ref.read(settingsStorageProvider).resetDefaults();
    state = AsyncData(reset);
  }
}

final providerConfigsProvider = AsyncNotifierProvider<ProviderConfigsNotifier,
    Map<ProviderType, ProviderConfig>>(
  ProviderConfigsNotifier.new,
);

class ProviderConfigsNotifier
    extends AsyncNotifier<Map<ProviderType, ProviderConfig>> {
  @override
  Future<Map<ProviderType, ProviderConfig>> build() async {
    final storage = ref.read(settingsStorageProvider);
    final vault = ref.read(secretKeyRepositoryProvider);
    final loaded = await storage.loadAll();
    final hydrated = <ProviderType, ProviderConfig>{};

    for (final entry in loaded.entries) {
      if (entry.value.authMode == ProviderAuthMode.onDevice) {
        hydrated[entry.key] = entry.value.copyWith(hasApiKey: true);
      } else if (entry.value.authMode == ProviderAuthMode.managedBackendToken) {
        final token = await vault.readManagedBackendToken();
        hydrated[entry.key] = entry.value.copyWith(
          hasApiKey: token != null && token.isNotEmpty,
        );
      } else {
        final hasKey = await vault.hasApiKey(entry.key);
        hydrated[entry.key] = entry.value.copyWith(hasApiKey: hasKey);
      }
    }
    return hydrated;
  }

  Future<void> saveApiKey(ProviderType type, String apiKey) async {
    final vault = ref.read(secretKeyRepositoryProvider);
    final storage = ref.read(settingsStorageProvider);
    final currentMap = Map<ProviderType, ProviderConfig>.from(
      state.value ?? ProviderConfig.defaultCatalog(),
    );
    final cfg = currentMap[type]!;
    if (cfg.authMode == ProviderAuthMode.managedBackendToken) {
      await vault.saveManagedBackendToken(apiKey);
    } else {
      await vault.saveApiKey(type, apiKey);
    }
    final updated = cfg.copyWith(
      hasApiKey: apiKey.trim().isNotEmpty,
      clearError: true,
    );
    currentMap[type] = updated;
    state = AsyncData(currentMap);
    await storage.save(updated);
  }

  Future<void> removeApiKey(ProviderType type) async {
    final vault = ref.read(secretKeyRepositoryProvider);
    final storage = ref.read(settingsStorageProvider);
    final currentMap = Map<ProviderType, ProviderConfig>.from(
      state.value ?? ProviderConfig.defaultCatalog(),
    );
    final cfg = currentMap[type]!;
    if (cfg.authMode == ProviderAuthMode.managedBackendToken) {
      await vault.deleteManagedBackendToken();
    } else {
      await vault.deleteApiKey(type);
    }
    final updated = cfg.copyWith(
      hasApiKey: false,
      isConnected: false,
      clearError: true,
    );
    currentMap[type] = updated;
    state = AsyncData(currentMap);
    await storage.save(updated);
  }

  Future<void> updateConfig(ProviderConfig updated) async {
    final storage = ref.read(settingsStorageProvider);
    final currentMap = Map<ProviderType, ProviderConfig>.from(
      state.value ?? ProviderConfig.defaultCatalog(),
    );
    currentMap[updated.type] = updated;
    state = AsyncData(currentMap);
    await storage.save(updated);
  }

  Future<ProviderTestResult> testConnection(ProviderType type) async {
    final currentMap = Map<ProviderType, ProviderConfig>.from(
      state.value ?? ProviderConfig.defaultCatalog(),
    );
    final cfg = currentMap[type]!;
    final vault = ref.read(secretKeyRepositoryProvider);
    final registry = ref.read(providerRegistryProvider);

    final secret = cfg.authMode == ProviderAuthMode.onDevice
        ? null
        : (cfg.authMode == ProviderAuthMode.managedBackendToken
            ? await vault.readManagedBackendToken()
            : await vault.readApiKey(type));

    final result = cfg.supportsSpeech
        ? await registry
            .speechFor(type)
            .testConnection(config: cfg, apiKeyOrToken: secret)
        : await registry
            .translationFor(type)
            .testConnection(config: cfg, apiKeyOrToken: secret);

    final nextCfg = cfg.copyWith(
      isConnected: result.success,
      lastLatencyMs: result.latencyMs,
      lastError: result.success ? null : result.errorMessage,
      clearError: result.success,
    );
    currentMap[type] = nextCfg;
    state = AsyncData(currentMap);
    await ref.read(settingsStorageProvider).save(nextCfg);
    return result;
  }
}

final subtitleSessionProvider =
    NotifierProvider<SubtitleSessionNotifier, SubtitleSessionState>(
  SubtitleSessionNotifier.new,
);

class SubtitleSessionNotifier extends Notifier<SubtitleSessionState> {
  SubtitleSessionController? _controller;

  @override
  SubtitleSessionState build() {
    if (_controller == null) {
      _controller = SubtitleSessionController(
        settingsReader: () =>
            ref.read(appSettingsProvider).value ?? AppSettings.defaults(),
        settingsWriter: (updated) => ref
            .read(appSettingsProvider.notifier)
            .updateSettings((_) => updated),
        secretKeys: ref.read(secretKeyRepositoryProvider),
        providerConfigs: ref.read(settingsStorageProvider),
        transcripts: ref.read(transcriptRepositoryProvider),
        entitlements: ref.read(entitlementRepositoryProvider),
        platformBridge: ref.read(platformBridgeProvider),
        providerRegistry: ref.read(providerRegistryProvider),
        languageDetector: ref.read(languageDetectorProvider),
        resourceMonitor: ref.read(deviceResourceMonitorProvider),
        policyCoordinator: const ResourcePolicyCoordinator(),
        errorRecovery: ErrorRecoveryCoordinator(
          logger: ref.read(secureLoggerProvider),
        ),
        settingsStorage: ref.read(settingsStorageProvider),
        logger: ref.read(secureLoggerProvider),
        onStateChanged: (next) {
          state = next;
        },
      );
      ref.onDispose(() {
        _controller?.dispose();
      });
    }
    return _controller!.state;
  }

  SubtitleSessionController get controller => _controller!;
}

final transcriptHistoryProvider =
    FutureProvider.family<List<TranscriptEntry>, String>((ref, query) {
  return ref.read(transcriptRepositoryProvider).query(searchQuery: query);
});

/// Resolves the UI locale following OS locale when `system`, defaulting to `en`.
Locale resolveAppLocale(AppLanguage preference, Locale? systemLocale) {
  return switch (preference) {
    AppLanguage.en => const Locale('en'),
    AppLanguage.fa => const Locale('fa'),
    AppLanguage.system =>
      systemLocale?.languageCode.toLowerCase() == 'fa'
          ? const Locale('fa')
          : const Locale('en'),
  };
}
