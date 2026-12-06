import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/entities/enums.dart';
import '../domain/entities/platform_models.dart';
import '../domain/entities/subtitle_models.dart';
import '../domain/repositories/repositories.dart';
import '../infrastructure/logging/secure_logger.dart';
import 'generated/native_bridge.g.dart';

/// Concrete Pigeon + EventChannel bridge to Android Kotlin and iOS Swift layers.
class NativePlatformBridge
    implements PlatformBridgeRepository, MatnbebinFlutterApi {
  NativePlatformBridge({
    MatnbebinHostApi? hostApi,
    EventChannel? audioEventChannel,
    required this.logger,
  })  : _hostApi = hostApi ?? MatnbebinHostApi(),
        _audioChannel =
            audioEventChannel ?? const EventChannel('com.matnbebin/audio_pcm_stream') {
    MatnbebinFlutterApi.setUp(this);
  }

  final MatnbebinHostApi _hostApi;
  final EventChannel _audioChannel;
  final SecureLogger logger;

  final StreamController<NativePlatformEvent> _eventsController =
      StreamController<NativePlatformEvent>.broadcast();

  Stream<Uint8List>? _audioStream;

  @override
  Stream<Uint8List> get pcmAudioStream => _audioStream ??= _audioChannel
      .receiveBroadcastStream()
      .where((event) => event is Uint8List)
      .cast<Uint8List>();

  @override
  Stream<NativePlatformEvent> get eventsStream => _eventsController.stream;

  @override
  Future<PlatformCapabilities> getCapabilities() async {
    final p = await _hostApi.getPlatformCapabilities();
    return PlatformCapabilities(
      supportsSystemAudioCapture: p.supportsSystemAudioCapture,
      supportsOverlay: p.supportsOverlay,
      supportsAppSwitchDetection: p.supportsAppSwitchDetection,
      supportsPlaybackStateDetection: p.supportsPlaybackStateDetection,
      supportsOnDeviceSpeech: p.supportsOnDeviceSpeech,
      supportsPipSubtitles: p.supportsPipSubtitles,
      supportsLiveActivity: p.supportsLiveActivity,
      osVersionLabel: p.osVersionLabel,
      androidSdkInt: p.androidSdkInt,
      limitationSummary: p.limitationSummary,
    );
  }

  @override
  Future<PermissionSnapshot> getPermissionStatus() async {
    final p = await _hostApi.getPermissionStatus();
    return PermissionSnapshot(
      microphoneGranted: p.microphoneGranted,
      overlayGranted: p.overlayGranted,
      notificationGranted: p.notificationGranted,
      usageStatsGranted: p.usageStatsGranted,
      notificationListenerGranted: p.notificationListenerGranted,
      speechRecognitionGranted: p.speechRecognitionGranted,
      mediaProjectionReady: p.mediaProjectionReady,
    );
  }

  @override
  Future<bool> requestMicrophonePermission() =>
      _hostApi.requestMicrophonePermission();

  @override
  Future<bool> requestNotificationPermission() =>
      _hostApi.requestNotificationPermission();

  @override
  Future<bool> requestOverlayPermission() =>
      _hostApi.requestOverlayPermission();

  @override
  Future<void> openUsageStatsSettings() => _hostApi.openUsageStatsSettings();

  @override
  Future<void> openNotificationListenerSettings() =>
      _hostApi.openNotificationListenerSettings();

  @override
  Future<void> openAppSettings() => _hostApi.openAppSettings();

  @override
  Future<void> openExternalUrl(String url) => _hostApi.openExternalUrl(url);

  @override
  Future<void> setAutoStartMonitoring(bool enabled) =>
      _hostApi.setAutoStartMonitoring(enabled);

  @override
  Future<bool> setMinimumMediaVolume() => _hostApi.setMinimumMediaVolume();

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
  }) {
    return _hostApi.startAudioCapture(
      CaptureConfigPigeon(
        sourceMode: sourceMode.name,
        preferredLanguageCode: preferredLanguageCode,
        preferOnDeviceSpeech: preferOnDeviceSpeech,
        sampleRateHz: sampleRateHz,
        providerType: providerType,
        apiKey: apiKey,
        endpointUrl: endpointUrl,
        speechModel: speechModel,
        translationModel: translationModel,
        targetLanguageCode: targetLanguageCode,
        outputMode: outputMode,
        qualityTier: qualityTier,
        translationStyle: translationStyle,
        censorProfanity: censorProfanity,
        maxLines: maxLines,
      ),
    );
  }

  @override
  Future<void> stopAudioCapture() => _hostApi.stopAudioCapture();

  @override
  Future<void> pauseAudioCapture() => _hostApi.pauseAudioCapture();

  @override
  Future<void> resumeAudioCapture() => _hostApi.resumeAudioCapture();

  @override
  Future<void> showOverlay(SubtitleStyleConfig style, {required bool isRtl}) {
    return _hostApi.showOverlay(_toOverlayConfig(style, isRtl: isRtl));
  }

  @override
  Future<void> updateOverlayConfig(
    SubtitleStyleConfig style, {
    required bool isRtl,
  }) {
    return _hostApi.updateOverlayConfig(_toOverlayConfig(style, isRtl: isRtl));
  }

  @override
  Future<void> updateOverlaySubtitle(
    SubtitleCue cue, {
    required SubtitleOutputMode outputMode,
    required String statusBadge,
  }) {
    return _hostApi.updateOverlaySubtitle(
      OverlaySubtitlePigeon(
        originalText: cue.originalText,
        translatedText: cue.translatedText,
        outputMode: outputMode.name,
        statusBadge: statusBadge,
        isInterim: !cue.isFinal,
        isPaused: cue.isPaused,
      ),
    );
  }

  @override
  Future<void> hideOverlay() => _hostApi.hideOverlay();

  @override
  Future<void> showAppSwitchPromptOverlay({
    required String packageName,
    required String appLabel,
    required String promptText,
    required String acceptLabel,
    required String declineLabel,
    required String turnOffAllLabel,
  }) {
    return _hostApi.showAppSwitchPromptOverlay(
      AppSwitchPromptPigeon(
        packageName: packageName,
        appLabel: appLabel,
        promptText: promptText,
        acceptLabel: acceptLabel,
        declineLabel: declineLabel,
        turnOffAllLabel: turnOffAllLabel,
      ),
    );
  }

  @override
  Future<void> showIosBroadcastPicker() => _hostApi.showIosBroadcastPicker();

  @override
  Future<bool> startIosPipSubtitles(
    SubtitleStyleConfig style, {
    required bool isRtl,
  }) {
    return _hostApi.startIosPipSubtitles(_toOverlayConfig(style, isRtl: isRtl));
  }

  @override
  Future<void> stopIosPipSubtitles() => _hostApi.stopIosPipSubtitles();

  @override
  Future<void> updateIosLiveActivity(
    SubtitleCue cue, {
    required SubtitleOutputMode outputMode,
    required String statusBadge,
  }) {
    return _hostApi.updateIosLiveActivity(
      OverlaySubtitlePigeon(
        originalText: cue.originalText,
        translatedText: cue.translatedText,
        outputMode: outputMode.name,
        statusBadge: statusBadge,
        isInterim: !cue.isFinal,
        isPaused: cue.isPaused,
      ),
    );
  }

  @override
  Future<void> startOnDeviceSpeech(String? languageTag) =>
      _hostApi.startOnDeviceSpeech(languageTag);

  @override
  Future<void> stopOnDeviceSpeech() => _hostApi.stopOnDeviceSpeech();

  @override
  Future<DeviceHealthSnapshot> getDeviceHealth() async {
    final p = await _hostApi.getDeviceHealth();
    return DeviceHealthSnapshot(
      thermalLevel: _parseThermal(p.thermalState),
      isLowPowerMode: p.isLowPowerMode,
      availableMemoryMb: p.availableMemoryMb,
      isOnCellular: false,
      isOffline: false,
    );
  }

  OverlayConfigPigeon _toOverlayConfig(
    SubtitleStyleConfig style, {
    required bool isRtl,
  }) {
    return OverlayConfigPigeon(
      fontSize: style.fontSize,
      widthFraction: style.widthFraction,
      textColorArgb: style.textColorArgb,
      originalTextColorArgb: style.originalTextColorArgb,
      translatedTextColorArgb: style.translatedTextColorArgb,
      backgroundColorArgb: style.backgroundColorArgb,
      backgroundOpacity: style.backgroundOpacity,
      maxLines: style.maxLines,
      position: style.position.name,
      customNormalizedX: style.customNormalizedX,
      customNormalizedY: style.customNormalizedY,
      safeMarginDp: style.safeMarginDp,
      positionLocked: style.positionLocked,
      isRtl: isRtl,
    );
  }

  // ---- MatnbebinFlutterApi Callbacks ----

  @override
  void onPlaybackStateChanged(bool isPlaying, String? packageName) {
    _emit(PlaybackStateChangedEvent(isPlaying: isPlaying, packageName: packageName));
  }

  @override
  void onForegroundAppChanged(String packageName, String appLabel) {
    _emit(ForegroundAppChangedEvent(packageName: packageName, appLabel: appLabel));
  }

  @override
  void onAppSwitchUserDecision(String decision, String packageName) {
    _emit(AppSwitchDecisionEvent(decision: decision, packageName: packageName));
  }

  @override
  void onOverlayPositionSaved(
    double normalizedX,
    double normalizedY,
    double widthFraction,
  ) {
    _emit(
      OverlayPositionSavedEvent(
        normalizedX: normalizedX,
        normalizedY: normalizedY,
        widthFraction: widthFraction,
      ),
    );
  }

  @override
  void onOverlayQuickAction(String action) {
    _emit(OverlayQuickActionEvent(action: action));
  }

  @override
  void onNativeSpeechResult(
    String text,
    String? languageCode,
    double confidence,
    bool isFinal,
  ) {
    _emit(
      NativeSpeechResultEvent(
        text: text,
        languageCode: languageCode,
        confidence: confidence,
        isFinal: isFinal,
      ),
    );
  }

  @override
  void onNativeError(String errorCode, String message) {
    logger.warning('NativeBridge', 'Native error [$errorCode]: $message');
    _emit(NativeErrorEvent(errorCode: errorCode, message: message));
  }

  @override
  void onThermalStateChanged(String thermalState) {
    _emit(ThermalStateChangedEvent(level: _parseThermal(thermalState)));
  }

  @override
  void onCaptureStateChanged(String state) {
    _emit(CaptureStateChangedEvent(state: state));
  }

  void _emit(NativePlatformEvent event) {
    if (!_eventsController.isClosed) {
      _eventsController.add(event);
    }
  }

  static ThermalLevel _parseThermal(String raw) {
    return ThermalLevel.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ThermalLevel.nominal,
    );
  }

  Future<void> dispose() async {
    MatnbebinFlutterApi.setUp(null);
    await _eventsController.close();
  }
}
