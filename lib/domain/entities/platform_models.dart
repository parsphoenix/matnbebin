import 'package:meta/meta.dart';

import 'enums.dart';

/// Real runtime OS capabilities reported by native platform checks.
@immutable
class PlatformCapabilities {
  /// Creates a [PlatformCapabilities] instance.
  const PlatformCapabilities({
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

  final bool supportsSystemAudioCapture;
  final bool supportsOverlay;
  final bool supportsAppSwitchDetection;
  final bool supportsPlaybackStateDetection;
  final bool supportsOnDeviceSpeech;
  final bool supportsPipSubtitles;
  final bool supportsLiveActivity;
  final String osVersionLabel;
  final int? androidSdkInt;
  final String? limitationSummary;
}

/// Live snapshot of OS permissions without assuming grant state.
@immutable
class PermissionSnapshot {
  /// Creates a [PermissionSnapshot].
  const PermissionSnapshot({
    required this.microphoneGranted,
    required this.overlayGranted,
    required this.notificationGranted,
    required this.usageStatsGranted,
    required this.notificationListenerGranted,
    required this.speechRecognitionGranted,
    required this.mediaProjectionReady,
  });

  final bool microphoneGranted;
  final bool overlayGranted;
  final bool notificationGranted;
  final bool usageStatsGranted;
  final bool notificationListenerGranted;
  final bool speechRecognitionGranted;
  final bool mediaProjectionReady;

  /// Whether essential microphone permission is available for fallback capture.
  bool get hasMinimumMicPermissions => microphoneGranted;

  /// Whether Android overlay + playback capture prerequisites are met.
  bool get hasAndroidFullOverlaySetup => microphoneGranted && overlayGranted;
}

/// Device battery, thermal, memory, and connectivity snapshot.
@immutable
class DeviceHealthSnapshot {
  /// Creates a [DeviceHealthSnapshot].
  const DeviceHealthSnapshot({
    required this.thermalLevel,
    required this.isLowPowerMode,
    required this.availableMemoryMb,
    required this.isOnCellular,
    required this.isOffline,
  });

  final ThermalLevel thermalLevel;
  final bool isLowPowerMode;
  final int availableMemoryMb;
  final bool isOnCellular;
  final bool isOffline;
}

/// Structured user-facing error record with recovery metadata.
@immutable
class AppErrorRecord {
  /// Creates an [AppErrorRecord].
  const AppErrorRecord({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.suggestedAction,
    required this.isRecoverable,
    required this.occurredAt,
    this.technicalDetail,
  });

  final String id;
  final MatnbebinErrorCategory category;
  final String title;
  final String message;
  final String suggestedAction;
  final bool isRecoverable;
  final DateTime occurredAt;
  final String? technicalDetail;
}
