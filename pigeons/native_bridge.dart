import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/generated/native_bridge.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/com/matnbebin/matnbebin/bridge/NativeBridge.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.matnbebin.matnbebin.bridge'),
    swiftOut: 'ios/Runner/Bridge/NativeBridge.g.swift',
    swiftOptions: SwiftOptions(),
  ),
)
class PlatformCapabilitiesPigeon {
  PlatformCapabilitiesPigeon({
    required this.supportsSystemAudioCapture,
    required this.supportsOverlay,
    required this.supportsAppSwitchDetection,
    required this.supportsPlaybackStateDetection,
    required this.supportsOnDeviceSpeech,
    required this.supportsPipSubtitles,
    required this.supportsLiveActivity,
    required this.osVersionLabel,
    this.androidSdkInt,
    this.limitationSummary,
  });

  bool supportsSystemAudioCapture;
  bool supportsOverlay;
  bool supportsAppSwitchDetection;
  bool supportsPlaybackStateDetection;
  bool supportsOnDeviceSpeech;
  bool supportsPipSubtitles;
  bool supportsLiveActivity;
  String osVersionLabel;
  int? androidSdkInt;
  String? limitationSummary;
}

class PermissionStatusPigeon {
  PermissionStatusPigeon({
    required this.microphoneGranted,
    required this.overlayGranted,
    required this.notificationGranted,
    required this.usageStatsGranted,
    required this.notificationListenerGranted,
    required this.speechRecognitionGranted,
    required this.mediaProjectionReady,
  });

  bool microphoneGranted;
  bool overlayGranted;
  bool notificationGranted;
  bool usageStatsGranted;
  bool notificationListenerGranted;
  bool speechRecognitionGranted;
  bool mediaProjectionReady;
}

class CaptureConfigPigeon {
  CaptureConfigPigeon({
    required this.sourceMode,
    this.preferredLanguageCode,
    required this.preferOnDeviceSpeech,
    required this.sampleRateHz,
    this.providerType,
    this.apiKey,
    this.endpointUrl,
    this.speechModel,
    this.translationModel,
    this.targetLanguageCode,
    this.outputMode,
    this.qualityTier,
    this.translationStyle,
    this.censorProfanity,
    this.maxLines,
  });

  /// 'systemPlayback', 'microphone', or 'replayKit'
  String sourceMode;
  String? preferredLanguageCode;
  bool preferOnDeviceSpeech;
  int sampleRateHz;
  String? providerType;
  String? apiKey;
  String? endpointUrl;
  String? speechModel;
  String? translationModel;
  String? targetLanguageCode;
  String? outputMode;
  String? qualityTier;
  String? translationStyle;
  bool? censorProfanity;
  int? maxLines;
}

class OverlayConfigPigeon {
  OverlayConfigPigeon({
    required this.fontSize,
    required this.widthFraction,
    required this.textColorArgb,
    required this.originalTextColorArgb,
    required this.translatedTextColorArgb,
    required this.backgroundColorArgb,
    required this.backgroundOpacity,
    required this.maxLines,
    required this.position,
    required this.customNormalizedX,
    required this.customNormalizedY,
    required this.safeMarginDp,
    required this.positionLocked,
    required this.isRtl,
  });

  double fontSize;
  double widthFraction;
  int textColorArgb;
  int originalTextColorArgb;
  int translatedTextColorArgb;
  int backgroundColorArgb;
  double backgroundOpacity;
  int maxLines;
  String position;
  double customNormalizedX;
  double customNormalizedY;
  double safeMarginDp;
  bool positionLocked;
  bool isRtl;
}

class OverlaySubtitlePigeon {
  OverlaySubtitlePigeon({
    required this.originalText,
    required this.translatedText,
    required this.outputMode,
    required this.statusBadge,
    required this.isInterim,
    required this.isPaused,
  });

  String originalText;
  String translatedText;
  String outputMode;
  String statusBadge;
  bool isInterim;
  bool isPaused;
}

class AppSwitchPromptPigeon {
  AppSwitchPromptPigeon({
    required this.packageName,
    required this.appLabel,
    required this.promptText,
    required this.acceptLabel,
    required this.declineLabel,
    required this.turnOffAllLabel,
  });

  String packageName;
  String appLabel;
  String promptText;
  String acceptLabel;
  String declineLabel;
  String turnOffAllLabel;
}

class DeviceHealthPigeon {
  DeviceHealthPigeon({
    required this.thermalState,
    required this.isLowPowerMode,
    required this.availableMemoryMb,
  });

  /// 'nominal', 'fair', 'serious', 'critical'
  String thermalState;
  bool isLowPowerMode;
  int availableMemoryMb;
}

@HostApi()
abstract class MatnbebinHostApi {
  @async
  PlatformCapabilitiesPigeon getPlatformCapabilities();

  @async
  PermissionStatusPigeon getPermissionStatus();

  @async
  bool requestMicrophonePermission();

  @async
  bool requestNotificationPermission();

  @async
  bool requestOverlayPermission();

  @async
  void openUsageStatsSettings();

  @async
  void openNotificationListenerSettings();

  @async
  void openAppSettings();

  @async
  void openExternalUrl(String url);

  @async
  void setAutoStartMonitoring(bool enabled);

  @async
  bool setMinimumMediaVolume();

  @async
  bool startAudioCapture(CaptureConfigPigeon config);

  @async
  void stopAudioCapture();

  @async
  void pauseAudioCapture();

  @async
  void resumeAudioCapture();

  @async
  void showOverlay(OverlayConfigPigeon config);

  @async
  void updateOverlayConfig(OverlayConfigPigeon config);

  @async
  void updateOverlaySubtitle(OverlaySubtitlePigeon subtitle);

  @async
  void hideOverlay();

  @async
  void showAppSwitchPromptOverlay(AppSwitchPromptPigeon prompt);

  @async
  void showIosBroadcastPicker();

  @async
  bool startIosPipSubtitles(OverlayConfigPigeon config);

  @async
  void stopIosPipSubtitles();

  @async
  void updateIosLiveActivity(OverlaySubtitlePigeon subtitle);

  @async
  void startOnDeviceSpeech(String? languageTag);

  @async
  void stopOnDeviceSpeech();

  @async
  DeviceHealthPigeon getDeviceHealth();
}

@FlutterApi()
abstract class MatnbebinFlutterApi {
  void onPlaybackStateChanged(bool isPlaying, String? packageName);

  void onForegroundAppChanged(String packageName, String appLabel);

  void onAppSwitchUserDecision(String decision, String packageName);

  void onOverlayPositionSaved(
    double normalizedX,
    double normalizedY,
    double widthFraction,
  );

  void onOverlayQuickAction(String action);

  void onNativeSpeechResult(
    String text,
    String? languageCode,
    double confidence,
    bool isFinal,
  );

  void onNativeError(String errorCode, String message);

  void onThermalStateChanged(String thermalState);

  void onCaptureStateChanged(String state);
}
