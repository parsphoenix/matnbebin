import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/ai_services/pipeline/language_detector_impl.dart';
import 'package:matnbebin/ai_services/providers/mlkit_translation_provider.dart';
import 'package:matnbebin/ai_services/providers/on_device_speech_provider.dart';
import 'package:matnbebin/ai_services/providers/provider_registry.dart';
import 'package:matnbebin/application/error_recovery_coordinator.dart';
import 'package:matnbebin/application/resource_policy_coordinator.dart';
import 'package:matnbebin/application/subtitle_session_controller.dart';
import 'package:matnbebin/data/datasources/settings_storage.dart';
import 'package:matnbebin/domain/entities/app_settings.dart';
import 'package:matnbebin/domain/entities/enums.dart';
import 'package:matnbebin/domain/entities/platform_models.dart';
import 'package:matnbebin/domain/entities/provider_models.dart';
import 'package:matnbebin/domain/entities/subtitle_models.dart';
import 'package:matnbebin/domain/repositories/repositories.dart';
import 'package:matnbebin/domain/services/ai_contracts.dart';
import 'package:matnbebin/infrastructure/logging/secure_logger.dart';
import 'package:matnbebin/infrastructure/monitoring/device_resource_monitor.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockSpeechProvider extends Mock implements SpeechProvider {}

class _MockTranslationProvider extends Mock implements TranslationProvider {}

class _MockResourceMonitor extends Mock implements DeviceResourceMonitor {}

class _FakeSecretKeys implements SecretKeyRepository {
  final Map<ProviderType, String> _keys = {
    ProviderType.gemini: 'test-gemini-key',
  };
  String? _backendToken;

  @override
  Future<void> deleteApiKey(ProviderType provider) async =>
      _keys.remove(provider);

  @override
  Future<void> deleteManagedBackendToken() async => _backendToken = null;

  @override
  Future<bool> hasApiKey(ProviderType provider) async =>
      _keys.containsKey(provider);

  @override
  Future<String?> readApiKey(ProviderType provider) async => _keys[provider];

  @override
  Future<String?> readManagedBackendToken() async => _backendToken;

  @override
  Future<void> saveApiKey(ProviderType provider, String apiKey) async =>
      _keys[provider] = apiKey;

  @override
  Future<void> saveManagedBackendToken(String token) async =>
      _backendToken = token;
}

class _FakeTranscriptRepo implements TranscriptRepository {
  final List<TranscriptEntry> items = [];

  @override
  Future<void> clearAll() async => items.clear();

  @override
  Future<void> deleteById(int id) async =>
      items.removeWhere((element) => element.id == id);

  @override
  Future<int> insert(TranscriptEntry entry) async {
    items.add(entry);
    return items.length;
  }

  @override
  Future<List<TranscriptEntry>> query({
    String? searchQuery,
    int limit = 200,
  }) async =>
      List.unmodifiable(items);
}

class _FakeEntitlementRepo implements EntitlementRepository {
  @override
  Future<SubscriptionEntitlement> getCurrentEntitlement({
    required bool isOnDevice,
  }) async =>
      SubscriptionEntitlement.byokOrLocal(isOnDevice: isOnDevice);
}

class _FakePlatformBridge implements PlatformBridgeRepository {
  final StreamController<Uint8List> pcmController =
      StreamController<Uint8List>.broadcast();
  final StreamController<NativePlatformEvent> eventController =
      StreamController<NativePlatformEvent>.broadcast();

  bool captureStartResult = true;
  bool overlayShown = false;
  int subtitleUpdates = 0;
  SubtitleCue? lastOverlayCue;
  bool appSwitchPromptShown = false;

  @override
  Stream<Uint8List> get pcmAudioStream => pcmController.stream;

  @override
  Stream<NativePlatformEvent> get eventsStream => eventController.stream;

  @override
  Future<PlatformCapabilities> getCapabilities() async =>
      const PlatformCapabilities(
        supportsSystemAudioCapture: true,
        supportsOverlay: true,
        supportsAppSwitchDetection: true,
        supportsPlaybackStateDetection: true,
        supportsOnDeviceSpeech: true,
        supportsPipSubtitles: false,
        supportsLiveActivity: false,
        osVersionLabel: 'Android 15 (API 35)',
        androidSdkInt: 35,
      );

  @override
  Future<PermissionSnapshot> getPermissionStatus() async =>
      const PermissionSnapshot(
        microphoneGranted: true,
        overlayGranted: true,
        notificationGranted: true,
        usageStatsGranted: true,
        notificationListenerGranted: true,
        speechRecognitionGranted: true,
        mediaProjectionReady: true,
      );

  @override
  Future<DeviceHealthSnapshot> getDeviceHealth() async =>
      const DeviceHealthSnapshot(
        thermalLevel: ThermalLevel.nominal,
        isLowPowerMode: false,
        availableMemoryMb: 2048,
        isOnCellular: false,
        isOffline: false,
      );

  @override
  Future<bool> startAudioCapture({
    required AudioSourceMode sourceMode,
    String? preferredLanguageCode,
    required bool preferOnDeviceSpeech,
    int sampleRateHz = 16000,
    String? providerType,
    String? apiKey,
    String? endpointUrl,
    String? speechModel,
    String? translationModel,
    String? targetLanguageCode,
    String? outputMode,
    String? qualityTier,
    String? translationStyle,
    bool censorProfanity = false,
    int maxLines = 2,
  }) async =>
      captureStartResult;

  @override
  Future<void> stopAudioCapture() async {}

  @override
  Future<void> pauseAudioCapture() async {}

  @override
  Future<void> resumeAudioCapture() async {}

  @override
  Future<void> showOverlay(SubtitleStyleConfig style, {required bool isRtl}) async {
    overlayShown = true;
  }

  @override
  Future<void> updateOverlayConfig(
    SubtitleStyleConfig style, {
    required bool isRtl,
  }) async {}

  @override
  Future<void> updateOverlaySubtitle(
    SubtitleCue cue, {
    required SubtitleOutputMode outputMode,
    required String statusBadge,
  }) async {
    subtitleUpdates++;
    lastOverlayCue = cue;
  }

  @override
  Future<void> hideOverlay() async {
    overlayShown = false;
  }

  @override
  Future<void> showAppSwitchPromptOverlay({
    required String packageName,
    required String appLabel,
    required String promptText,
    required String acceptLabel,
    required String declineLabel,
    required String turnOffAllLabel,
  }) async {
    appSwitchPromptShown = true;
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openExternalUrl(String url) async {}

  @override
  Future<void> setAutoStartMonitoring(bool enabled) async {}

  @override
  Future<bool> setMinimumMediaVolume() async => true;

  @override
  Future<void> openNotificationListenerSettings() async {}

  @override
  Future<void> openUsageStatsSettings() async {}

  @override
  Future<bool> requestMicrophonePermission() async => true;

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<bool> requestOverlayPermission() async => true;

  @override
  Future<void> showIosBroadcastPicker() async {}

  @override
  Future<bool> startIosPipSubtitles(
    SubtitleStyleConfig style, {
    required bool isRtl,
  }) async =>
      false;

  @override
  Future<void> startOnDeviceSpeech(String? languageTag) async {}

  @override
  Future<void> stopIosPipSubtitles() async {}

  @override
  Future<void> stopOnDeviceSpeech() async {}

  @override
  Future<void> updateIosLiveActivity(
    SubtitleCue cue, {
    required SubtitleOutputMode outputMode,
    required String statusBadge,
  }) async {}
}

void main() {
  late AppSettings settings;
  late _FakePlatformBridge bridge;
  late _FakeTranscriptRepo transcriptRepo;
  late _MockSpeechProvider mockSpeech;
  late _MockTranslationProvider mockTranslation;
  late _MockResourceMonitor mockResourceMonitor;
  late StreamController<ConnectivityBatterySnapshot> netStream;
  late SubtitleSessionController controller;

  setUpAll(() {
    registerFallbackValue(
      SpeechRecognitionRequest(
        pcm16MonoBytes: Uint8List(0),
        sampleRateHz: 16000,
        sequenceId: 1,
        qualityTier: AiQualityTier.balanced,
      ),
    );
    registerFallbackValue(
      const TranslationRequest(
        text: '',
        sourceLanguageCode: 'en',
        targetLanguageCode: 'fa',
        style: TranslationStyle.smartNatural,
        censorProfanity: false,
        qualityTier: AiQualityTier.balanced,
      ),
    );
    registerFallbackValue(ProviderConfig.defaultCatalog()[ProviderType.gemini]!);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = AppSettings.defaults().copyWith(
      onboardingCompleted: true,
      activationMode: ActivationMode.autoSupportedApps,
      speechSourceLanguage: 'auto',
      targetLanguageCode: 'fa',
      outputMode: SubtitleOutputMode.bilingual,
      qualityTier: AiQualityTier.balanced,
    );
    bridge = _FakePlatformBridge();
    transcriptRepo = _FakeTranscriptRepo();
    mockSpeech = _MockSpeechProvider();
    mockTranslation = _MockTranslationProvider();
    mockResourceMonitor = _MockResourceMonitor();
    netStream = StreamController<ConnectivityBatterySnapshot>.broadcast();

    when(() => mockResourceMonitor.start()).thenAnswer(
      (_) async => const ConnectivityBatterySnapshot(
        isOffline: false,
        isOnCellular: false,
        isOnWifi: true,
        switchedToCellular: false,
        isBatterySaver: false,
        batteryLevel: 95,
      ),
    );
    when(() => mockResourceMonitor.stream).thenAnswer((_) => netStream.stream);

    final logger = SecureLogger();
    final registry = ProviderRegistry(
      geminiSpeech: mockSpeech,
      geminiTranslation: mockTranslation,
      openAiSpeech: mockSpeech,
      openAiTranslation: mockTranslation,
      deepgramSpeech: mockSpeech,
      customGatewaySpeech: mockSpeech,
      customGatewayTranslation: mockTranslation,
      onDeviceSpeech: OnDeviceSpeechProvider(platformBridge: bridge),
      mlKitTranslation: MlKitTranslationProvider(),
    );

    controller = SubtitleSessionController(
      settingsReader: () => settings,
      settingsWriter: (updated) async => settings = updated,
      secretKeys: _FakeSecretKeys(),
      providerConfigs: SettingsStorage(),
      transcripts: transcriptRepo,
      entitlements: _FakeEntitlementRepo(),
      platformBridge: bridge,
      providerRegistry: registry,
      languageDetector: HybridLanguageDetector(mlKitIdentifier: null),
      resourceMonitor: mockResourceMonitor,
      policyCoordinator: const ResourcePolicyCoordinator(),
      errorRecovery: ErrorRecoveryCoordinator(logger: logger),
      settingsStorage: SettingsStorage(),
      logger: logger,
      onStateChanged: (_) {},
    );
    await controller.initialize();
  });

  tearDown(() async {
    await controller.dispose();
    await bridge.pcmController.close();
    await bridge.eventController.close();
    await netStream.close();
  });

  test('enforces cloud consent gate, runs pipeline, and respects privacy off', () async {
    when(
      () => mockSpeech.transcribeChunk(
        any(),
        config: any(named: 'config'),
        apiKeyOrToken: any(named: 'apiKeyOrToken'),
      ),
    ).thenAnswer(
      (_) async => const SpeechRecognitionResult(
        text: 'Welcome to the lecture',
        detectedLanguageCode: 'en',
        languageConfidence: 0.95,
        isFinal: true,
        audioDurationSeconds: 1.5,
        sequenceId: 1,
      ),
    );
    when(
      () => mockTranslation.translate(
        any(),
        config: any(named: 'config'),
        apiKeyOrToken: any(named: 'apiKeyOrToken'),
      ),
    ).thenAnswer(
      (_) async => const TranslationResult(
        translatedText: 'به این سخنرانی خوش آمدید',
        detectedSourceLanguage: 'en',
      ),
    );

    // 1. Consent gate blocks unconsented Cloud start.
    await controller.startSession();
    expect(controller.state.cloudConsentPending, isTrue);
    expect(controller.state.isRunning, isFalse);

    // 2. Accept consent -> starts capture & overlay.
    await controller.acceptCloudConsentAndStart();
    expect(controller.state.isRunning, isTrue);
    expect(bridge.overlayShown, isTrue);

    // 3. Push 1.6s of simulated speech PCM16.
    final speechFrame = Uint8List(51200); // > 1500ms * 32 bytes/ms
    final bd = ByteData.sublistView(speechFrame);
    for (var i = 0; i < speechFrame.length ~/ 2; i++) {
      bd.setInt16(i * 2, i.isEven ? 4200 : -4200, Endian.little);
    }
    bridge.pcmController.add(speechFrame);
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(controller.state.currentCue, isNotNull);
    expect(controller.state.currentCue!.originalText, equals('Welcome to the lecture'));
    expect(controller.state.currentCue!.translatedText, equals('به این سخنرانی خوش آمدید'));
    expect(bridge.subtitleUpdates, equals(1));
    // Transcript saving defaults to false -> zero persisted entries.
    expect(transcriptRepo.items, isEmpty);

    // 4. Playback pause preserves existing text cleanly and sets isPaused=true.
    bridge.eventController.add(
      const PlaybackStateChangedEvent(isPlaying: false, packageName: 'com.google.android.youtube'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(controller.state.engineState, equals(SubtitleEngineState.paused));
    expect(controller.state.currentCue?.isPaused, isTrue);
    expect(controller.state.currentCue?.translatedText, equals('به این سخنرانی خوش آمدید'));

    // 5. App-switch prompt & full shutoff decision stops auto-start.
    bridge.eventController.add(
      const ForegroundAppChangedEvent(
        packageName: 'com.instagram.android',
        appLabel: 'Instagram',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(bridge.appSwitchPromptShown, isTrue);

    await controller.respondToAppSwitch('turnOffAll');
    expect(settings.activationMode, equals(ActivationMode.completelyOff));
    expect(controller.state.isRunning, isFalse);
    expect(bridge.overlayShown, isFalse);
  });

  test('handles permission denial gracefully without crashing', () async {
    settings = settings.copyWith(cloudAudioConsentAccepted: true);
    bridge.captureStartResult = false;

    await controller.startSession();
    expect(controller.state.engineState, equals(SubtitleEngineState.error));
    expect(
      controller.state.errors.first.category,
      equals(MatnbebinErrorCategory.permissionDenied),
    );
  });

  test('ignores short silence and only reports unexpected background stop', () async {
    settings = settings.copyWith(cloudAudioConsentAccepted: true);
    await controller.startSession();
    expect(controller.state.isRunning, isTrue);

    // 30 zeroed frames (3 seconds) must NOT trigger spurious noAudio error.
    final silentFrame = Uint8List(3200);
    for (var i = 0; i < 30; i++) {
      bridge.pcmController.add(silentFrame);
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      controller.state.errors.where((e) => e.category == MatnbebinErrorCategory.noAudio),
      isEmpty,
    );

    // Normal stop (or native overlay stop) must NOT emit backgroundStopped error.
    await controller.stopSession();
    expect(
      controller.state.errors
          .where((e) => e.category == MatnbebinErrorCategory.backgroundStopped),
      isEmpty,
    );

    await controller.startSession();
    bridge.eventController.add(const CaptureStateChangedEvent(state: 'stopped_by_overlay'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.state.isRunning, isFalse);
    expect(
      controller.state.errors
          .where((e) => e.category == MatnbebinErrorCategory.backgroundStopped),
      isEmpty,
    );

    // Unexpected projection/system stop while running emits backgroundStopped once.
    await controller.startSession();
    bridge.eventController.add(const CaptureStateChangedEvent(state: 'stopped_unexpected'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      controller.state.errors
          .where((e) => e.category == MatnbebinErrorCategory.backgroundStopped)
          .length,
      equals(1),
    );
  });

  test('manual pause stays paused even if playback events fire', () async {
    settings = settings.copyWith(cloudAudioConsentAccepted: true);
    await controller.startSession();
    expect(controller.state.engineState, equals(SubtitleEngineState.listening));

    await controller.pauseSession();
    expect(controller.state.engineState, equals(SubtitleEngineState.paused));

    bridge.eventController.add(
      const PlaybackStateChangedEvent(isPlaying: true, packageName: 'com.google.android.youtube'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(controller.state.engineState, equals(SubtitleEngineState.paused));

    await controller.resumeSession();
    expect(controller.state.engineState, equals(SubtitleEngineState.listening));
  });

  test('maps native volume_muted event to volumeMuted recovery category', () async {
    settings = settings.copyWith(cloudAudioConsentAccepted: true);
    await controller.startSession();
    bridge.eventController.add(
      const NativeErrorEvent(
        errorCode: 'volume_muted',
        message: 'Media volume is 0',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(
      controller.state.errors
          .where((e) => e.category == MatnbebinErrorCategory.volumeMuted),
      isNotEmpty,
    );
  });
}
