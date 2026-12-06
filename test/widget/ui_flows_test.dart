import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matnbebin/app/app.dart';
import 'package:matnbebin/app/providers.dart';
import 'package:matnbebin/app/router.dart';
import 'package:matnbebin/domain/entities/app_settings.dart';
import 'package:matnbebin/domain/entities/enums.dart';
import 'package:matnbebin/domain/entities/platform_models.dart';
import 'package:matnbebin/domain/entities/subtitle_models.dart';
import 'package:matnbebin/domain/repositories/repositories.dart';
import 'package:matnbebin/infrastructure/logging/secure_logger.dart';
import 'package:matnbebin/infrastructure/monitoring/device_resource_monitor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestSecretRepo implements SecretKeyRepository {
  @override
  Future<void> deleteApiKey(ProviderType provider) async {}

  @override
  Future<void> deleteManagedBackendToken() async {}

  @override
  Future<bool> hasApiKey(ProviderType provider) async => true;

  @override
  Future<String?> readApiKey(ProviderType provider) async => 'test-key';

  @override
  Future<String?> readManagedBackendToken() async => null;

  @override
  Future<void> saveApiKey(ProviderType provider, String apiKey) async {}

  @override
  Future<void> saveManagedBackendToken(String token) async {}
}

class _TestTranscriptRepo implements TranscriptRepository {
  @override
  Future<void> clearAll() async {}

  @override
  Future<void> deleteById(int id) async {}

  @override
  Future<int> insert(TranscriptEntry entry) async => 1;

  @override
  Future<List<TranscriptEntry>> query({
    String? searchQuery,
    int limit = 200,
  }) async =>
      const [];
}

class _TestResourceMonitor extends DeviceResourceMonitor {
  _TestResourceMonitor() : super(logger: SecureLogger());

  final _ctrl = StreamController<ConnectivityBatterySnapshot>.broadcast();

  @override
  Stream<ConnectivityBatterySnapshot> get stream => _ctrl.stream;

  @override
  Future<ConnectivityBatterySnapshot> start() async {
    return const ConnectivityBatterySnapshot(
      isOffline: false,
      isOnCellular: false,
      isOnWifi: true,
      switchedToCellular: false,
      isBatterySaver: false,
      batteryLevel: 90,
    );
  }

  @override
  Future<void> dispose() async {
    await _ctrl.close();
  }
}

class _TestPlatformBridge implements PlatformBridgeRepository {
  final _pcmCtrl = StreamController<Uint8List>.broadcast();
  final _evtCtrl = StreamController<NativePlatformEvent>.broadcast();

  @override
  Stream<Uint8List> get pcmAudioStream => _pcmCtrl.stream;

  @override
  Stream<NativePlatformEvent> get eventsStream => _evtCtrl.stream;

  @override
  Future<PlatformCapabilities> getCapabilities() async =>
      const PlatformCapabilities(
        supportsSystemAudioCapture: true,
        supportsOverlay: true,
        supportsAppSwitchDetection: true,
        supportsPlaybackStateDetection: true,
        supportsOnDeviceSpeech: false,
        supportsPipSubtitles: false,
        supportsLiveActivity: false,
        osVersionLabel: 'Android 15 (API 35)',
        androidSdkInt: 35,
      );

  @override
  Future<PermissionSnapshot> getPermissionStatus() async =>
      const PermissionSnapshot(
        microphoneGranted: false,
        overlayGranted: false,
        notificationGranted: false,
        usageStatsGranted: false,
        notificationListenerGranted: false,
        speechRecognitionGranted: false,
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
  Future<bool> requestMicrophonePermission() async => false; // Declined test!

  @override
  Future<bool> requestNotificationPermission() async => false;

  @override
  Future<bool> requestOverlayPermission() async => false;

  final List<String> openedUrls = [];

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openExternalUrl(String url) async {
    openedUrls.add(url);
  }

  @override
  Future<void> setAutoStartMonitoring(bool enabled) async {}

  @override
  Future<bool> setMinimumMediaVolume() async => true;

  @override
  Future<void> openNotificationListenerSettings() async {}

  @override
  Future<void> openUsageStatsSettings() async {}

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
      true;

  @override
  Future<void> stopAudioCapture() async {}

  @override
  Future<void> pauseAudioCapture() async {}

  @override
  Future<void> resumeAudioCapture() async {}

  @override
  Future<void> showOverlay(SubtitleStyleConfig style, {required bool isRtl}) async {}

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
  }) async {}

  @override
  Future<void> hideOverlay() async {}

  @override
  Future<void> showAppSwitchPromptOverlay({
    required String packageName,
    required String appLabel,
    required String promptText,
    required String acceptLabel,
    required String declineLabel,
    required String turnOffAllLabel,
  }) async {}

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

Widget _buildTestApp({
  Key? appKey,
  required String initialRoute,
  AppSettings? initialSettings,
}) {
  return ProviderScope(
    overrides: [
      secretKeyRepositoryProvider.overrideWithValue(_TestSecretRepo()),
      transcriptRepositoryProvider.overrideWithValue(_TestTranscriptRepo()),
      deviceResourceMonitorProvider.overrideWithValue(_TestResourceMonitor()),
      platformBridgeProvider.overrideWithValue(_TestPlatformBridge()),
      if (initialSettings != null)
        appSettingsProvider.overrideWith(() => _FixedSettingsNotifier(initialSettings)),
    ],
    child: MatnbebinApp(key: appKey, initialRoute: initialRoute),
  );
}

class _FixedSettingsNotifier extends AppSettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  Future<AppSettings> build() async => _initial;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home renders Matnbebin core cards and shows cloud consent dialog', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        initialRoute: MatnbebinRouter.home,
        initialSettings: AppSettings.defaults().copyWith(
          onboardingCompleted: true,
          uiLanguage: AppLanguage.en,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Matnbebin'), findsOneWidget);
    expect(find.text('Start Subtitles'), findsOneWidget);
    expect(find.text('Target Language'), findsOneWidget);
    expect(find.text('AI Mode'), findsOneWidget);
    expect(find.text('Subtitle Appearance'), findsOneWidget);

    await tester.tap(find.text('Start Subtitles'));
    await tester.pumpAndSettle();

    expect(find.text('Allow Cloud Audio Processing?'), findsOneWidget);
    await tester.tap(find.text('Use On-Device Instead'));
    await tester.pumpAndSettle();

    expect(find.text('On-Device AI'), findsOneWidget);
  });

  testWidgets('Language switch sets Persian RTL and updates home copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        initialRoute: MatnbebinRouter.languages,
        initialSettings: AppSettings.defaults().copyWith(
          onboardingCompleted: true,
          uiLanguage: AppLanguage.en,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('فارسی'));
    await tester.pumpAndSettle();

    expect(find.text('تنظیمات زبان'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('تنظیمات زبان')));
    expect(dir, equals(TextDirection.rtl));
  });

  testWidgets('General Settings switches Theme between Dark and Light', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        initialRoute: MatnbebinRouter.settings,
        initialSettings: AppSettings.defaults().copyWith(
          onboardingCompleted: true,
          uiLanguage: AppLanguage.en,
          themePreference: AppThemePreference.dark,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('General Settings'))).brightness,
      equals(Brightness.dark),
    );

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('General Settings'))).brightness,
      equals(Brightness.light),
    );
  });

  testWidgets('Onboarding traverses all 9 steps including Gemini key setup cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        initialRoute: MatnbebinRouter.onboarding,
        initialSettings: AppSettings.defaults().copyWith(
          uiLanguage: AppLanguage.en,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Matnbebin'), findsOneWidget);

    for (var step = 0; step < 4; step++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    // Step 5 (index 4): Gemini API key setup + direct Google AI Studio link.
    expect(find.text('Connect Gemini API Key'), findsOneWidget);
    expect(find.text('https://aistudio.google.com/apikey'), findsOneWidget);
    expect(find.text('Get Gemini API Key (Google AI Studio)'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Essential Permissions'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 7 (index 6): Permissions request -> decline mic permission -> zero crash!
    expect(find.text('Enable Platform Permissions'), findsOneWidget);
    await tester.tap(find.text('Grant Permission').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Device Compatibility Check'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('How to Start Live Subtitles'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Start Subtitles'), findsOneWidget);
  });

  testWidgets('All secondary screens render cleanly with zero exceptions', (
    tester,
  ) async {
    final routesAndTitles = <String, String>{
      MatnbebinRouter.appearance: 'Subtitle Appearance',
      MatnbebinRouter.aiSettings: 'AI Settings',
      MatnbebinRouter.providers: 'AI Provider Management',
      MatnbebinRouter.compatibility: 'Permissions & Compatibility',
      MatnbebinRouter.status: 'Processing Status',
      MatnbebinRouter.privacy: 'Privacy Settings',
      MatnbebinRouter.history: 'Transcript History',
      MatnbebinRouter.help: 'Help & Support',
      MatnbebinRouter.about: 'About Matnbebin',
      MatnbebinRouter.errors: 'Error & Recovery',
    };

    for (final entry in routesAndTitles.entries) {
      await tester.pumpWidget(
        _buildTestApp(
          appKey: ValueKey(entry.key),
          initialRoute: entry.key,
          initialSettings: AppSettings.defaults().copyWith(
            onboardingCompleted: true,
            uiLanguage: AppLanguage.en,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
  });
}
