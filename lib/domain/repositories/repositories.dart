import 'dart:async';
import 'dart:typed_data';

import '../entities/app_settings.dart';
import '../entities/enums.dart';
import '../entities/platform_models.dart';
import '../entities/provider_models.dart';
import '../entities/subtitle_models.dart';

/// Persistent local settings repository.
abstract class SettingsRepository {
  Future<AppSettings> loadSettings();

  Future<void> saveSettings(AppSettings settings);

  Future<AppSettings> resetDefaults();
}

/// Encrypted credential storage backed by Android Keystore / iOS Keychain.
abstract class SecretKeyRepository {
  Future<void> saveApiKey(ProviderType provider, String apiKey);

  Future<String?> readApiKey(ProviderType provider);

  Future<void> deleteApiKey(ProviderType provider);

  Future<bool> hasApiKey(ProviderType provider);

  Future<void> saveManagedBackendToken(String token);

  Future<String?> readManagedBackendToken();

  Future<void> deleteManagedBackendToken();
}

/// Persists non-secret AI provider settings (endpoints, models, last test).
abstract class ProviderConfigRepository {
  Future<Map<ProviderType, ProviderConfig>> loadAll();

  Future<void> save(ProviderConfig config);

  Future<void> resetAll();
}

/// Optional transcript history store (disabled by default for privacy).
abstract class TranscriptRepository {
  Future<int> insert(TranscriptEntry entry);

  Future<List<TranscriptEntry>> query({String? searchQuery, int limit = 200});

  Future<void> deleteById(int id);

  Future<void> clearAll();
}

/// Phase 2-ready subscription and quota repository.
abstract class EntitlementRepository {
  Future<SubscriptionEntitlement> getCurrentEntitlement({
    required bool isOnDevice,
  });
}

/// Native events pushed asynchronously from Kotlin/Swift to Dart.
sealed class NativePlatformEvent {
  const NativePlatformEvent();
}

final class PlaybackStateChangedEvent extends NativePlatformEvent {
  const PlaybackStateChangedEvent({
    required this.isPlaying,
    this.packageName,
  });

  final bool isPlaying;
  final String? packageName;
}

final class ForegroundAppChangedEvent extends NativePlatformEvent {
  const ForegroundAppChangedEvent({
    required this.packageName,
    required this.appLabel,
  });

  final String packageName;
  final String appLabel;
}

final class AppSwitchDecisionEvent extends NativePlatformEvent {
  const AppSwitchDecisionEvent({
    required this.decision,
    required this.packageName,
  });

  /// 'accept', 'decline', or 'turnOffAll'
  final String decision;
  final String packageName;
}

final class OverlayPositionSavedEvent extends NativePlatformEvent {
  const OverlayPositionSavedEvent({
    required this.normalizedX,
    required this.normalizedY,
    required this.widthFraction,
  });

  final double normalizedX;
  final double normalizedY;
  final double widthFraction;
}

final class OverlayQuickActionEvent extends NativePlatformEvent {
  const OverlayQuickActionEvent({required this.action});

  final String action;
}

final class NativeSpeechResultEvent extends NativePlatformEvent {
  const NativeSpeechResultEvent({
    required this.text,
    this.languageCode,
    required this.confidence,
    required this.isFinal,
  });

  final String text;
  final String? languageCode;
  final double confidence;
  final bool isFinal;
}

final class NativeErrorEvent extends NativePlatformEvent {
  const NativeErrorEvent({
    required this.errorCode,
    required this.message,
  });

  final String errorCode;
  final String message;
}

final class ThermalStateChangedEvent extends NativePlatformEvent {
  const ThermalStateChangedEvent({required this.level});

  final ThermalLevel level;
}

final class CaptureStateChangedEvent extends NativePlatformEvent {
  const CaptureStateChangedEvent({required this.state});

  final String state;
}

/// Abstract bridge to native Android (Kotlin) and iOS (Swift) engines.
abstract class PlatformBridgeRepository {
  Stream<Uint8List> get pcmAudioStream;

  Stream<NativePlatformEvent> get eventsStream;

  Future<PlatformCapabilities> getCapabilities();

  Future<PermissionSnapshot> getPermissionStatus();

  Future<bool> requestMicrophonePermission();

  Future<bool> requestNotificationPermission();

  Future<bool> requestOverlayPermission();

  Future<void> openUsageStatsSettings();

  Future<void> openNotificationListenerSettings();

  Future<void> openAppSettings();

  Future<void> openExternalUrl(String url);

  Future<void> setAutoStartMonitoring(bool enabled);

  Future<bool> setMinimumMediaVolume();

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
  });

  Future<void> stopAudioCapture();

  Future<void> pauseAudioCapture();

  Future<void> resumeAudioCapture();

  Future<void> showOverlay(SubtitleStyleConfig style, {required bool isRtl});

  Future<void> updateOverlayConfig(
    SubtitleStyleConfig style, {
    required bool isRtl,
  });

  Future<void> updateOverlaySubtitle(
    SubtitleCue cue, {
    required SubtitleOutputMode outputMode,
    required String statusBadge,
  });

  Future<void> hideOverlay();

  Future<void> showAppSwitchPromptOverlay({
    required String packageName,
    required String appLabel,
    required String promptText,
    required String acceptLabel,
    required String declineLabel,
    required String turnOffAllLabel,
  });

  Future<void> showIosBroadcastPicker();

  Future<bool> startIosPipSubtitles(
    SubtitleStyleConfig style, {
    required bool isRtl,
  });

  Future<void> stopIosPipSubtitles();

  Future<void> updateIosLiveActivity(
    SubtitleCue cue, {
    required SubtitleOutputMode outputMode,
    required String statusBadge,
  });

  Future<void> startOnDeviceSpeech(String? languageTag);

  Future<void> stopOnDeviceSpeech();

  Future<DeviceHealthSnapshot> getDeviceHealth();
}
