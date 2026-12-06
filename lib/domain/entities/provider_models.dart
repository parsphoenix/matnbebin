import 'package:meta/meta.dart';

import 'enums.dart';

/// Non-secret configuration for an AI provider adapter.
///
/// Secrets such as API keys or session tokens never reside here; they are
/// fetched strictly at request time from [SecureKeyVault].
@immutable
class ProviderConfig {
  /// Creates a [ProviderConfig].
  const ProviderConfig({
    required this.type,
    required this.displayName,
    required this.authMode,
    required this.endpointUrl,
    required this.speechModel,
    required this.translationModel,
    required this.supportsSpeech,
    required this.supportsTranslation,
    this.hasApiKey = false,
    this.isConnected = false,
    this.lastLatencyMs,
    this.lastError,
  });

  /// Returns default catalog configurations for all supported providers.
  static Map<ProviderType, ProviderConfig> defaultCatalog() {
    return {
      ProviderType.gemini: const ProviderConfig(
        type: ProviderType.gemini,
        displayName: 'Google Gemini',
        authMode: ProviderAuthMode.byokLocalKey,
        endpointUrl: 'https://generativelanguage.googleapis.com/v1beta',
        speechModel: 'gemini-3.5-transcribe-live',
        translationModel: 'gemini-3.5-flash-lite',
        supportsSpeech: true,
        supportsTranslation: true,
      ),
      ProviderType.openAi: const ProviderConfig(
        type: ProviderType.openAi,
        displayName: 'OpenAI',
        authMode: ProviderAuthMode.byokLocalKey,
        endpointUrl: 'https://api.openai.com/v1',
        speechModel: 'gpt-transcribe',
        translationModel: 'gpt-4.1-mini',
        supportsSpeech: true,
        supportsTranslation: true,
      ),
      ProviderType.deepgram: const ProviderConfig(
        type: ProviderType.deepgram,
        displayName: 'Deepgram Nova-3',
        authMode: ProviderAuthMode.byokLocalKey,
        endpointUrl: 'https://api.deepgram.com/v1',
        speechModel: 'nova-3',
        translationModel: '',
        supportsSpeech: true,
        supportsTranslation: false,
      ),
      ProviderType.customGateway: const ProviderConfig(
        type: ProviderType.customGateway,
        displayName: 'Custom Gateway / Managed Backend',
        authMode: ProviderAuthMode.managedBackendToken,
        endpointUrl: 'https://api.matnbebin.example/v1',
        speechModel: 'gpt-transcribe',
        translationModel: 'gemini-3.8-flash',
        supportsSpeech: true,
        supportsTranslation: true,
      ),
      ProviderType.onDeviceNative: const ProviderConfig(
        type: ProviderType.onDeviceNative,
        displayName: 'On-Device OS Speech',
        authMode: ProviderAuthMode.onDevice,
        endpointUrl: 'local://native-speech',
        speechModel: 'system-speech-recognizer',
        translationModel: '',
        supportsSpeech: true,
        supportsTranslation: false,
        hasApiKey: true,
        isConnected: true,
      ),
      ProviderType.mlKitOffline: const ProviderConfig(
        type: ProviderType.mlKitOffline,
        displayName: 'Google ML Kit Offline',
        authMode: ProviderAuthMode.onDevice,
        endpointUrl: 'local://mlkit-translation',
        speechModel: '',
        translationModel: 'mlkit-nmt-offline',
        supportsSpeech: false,
        supportsTranslation: true,
        hasApiKey: true,
        isConnected: true,
      ),
    };
  }

  /// Deserializes non-secret fields from JSON.
  factory ProviderConfig.fromJson(Map<String, dynamic> json) {
    final type = ProviderType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => ProviderType.gemini,
    );
    final base = defaultCatalog()[type]!;
    return base.copyWith(
      authMode: ProviderAuthMode.values.firstWhere(
        (e) => e.name == json['authMode'],
        orElse: () => base.authMode,
      ),
      endpointUrl: json['endpointUrl'] as String? ?? base.endpointUrl,
      speechModel: json['speechModel'] as String? ?? base.speechModel,
      translationModel:
          json['translationModel'] as String? ?? base.translationModel,
      isConnected: json['isConnected'] as bool? ?? base.isConnected,
      lastLatencyMs: json['lastLatencyMs'] as int?,
      lastError: json['lastError'] as String?,
    );
  }

  final ProviderType type;
  final String displayName;
  final ProviderAuthMode authMode;
  final String endpointUrl;
  final String speechModel;
  final String translationModel;
  final bool supportsSpeech;
  final bool supportsTranslation;
  final bool hasApiKey;
  final bool isConnected;
  final int? lastLatencyMs;
  final String? lastError;

  /// Returns a modified copy.
  ProviderConfig copyWith({
    ProviderAuthMode? authMode,
    String? endpointUrl,
    String? speechModel,
    String? translationModel,
    bool? hasApiKey,
    bool? isConnected,
    int? lastLatencyMs,
    String? lastError,
    bool clearError = false,
  }) {
    return ProviderConfig(
      type: type,
      displayName: displayName,
      authMode: authMode ?? this.authMode,
      endpointUrl: endpointUrl ?? this.endpointUrl,
      speechModel: speechModel ?? this.speechModel,
      translationModel: translationModel ?? this.translationModel,
      supportsSpeech: supportsSpeech,
      supportsTranslation: supportsTranslation,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      isConnected: isConnected ?? this.isConnected,
      lastLatencyMs: lastLatencyMs ?? this.lastLatencyMs,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  /// Serializes non-secret fields to JSON.
  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'authMode': authMode.name,
      'endpointUrl': endpointUrl,
      'speechModel': speechModel,
      'translationModel': translationModel,
      'isConnected': isConnected,
      'lastLatencyMs': lastLatencyMs,
      'lastError': lastError,
    };
  }
}

/// Outcome of probing a provider connection.
@immutable
class ProviderTestResult {
  /// Creates a [ProviderTestResult].
  const ProviderTestResult({
    required this.success,
    required this.latencyMs,
    this.statusCode,
    this.errorMessage,
  });

  final bool success;
  final int latencyMs;
  final int? statusCode;
  final String? errorMessage;
}

/// Accurate local API and audio usage counters.
@immutable
class UsageMetrics {
  /// Creates a [UsageMetrics] snapshot.
  const UsageMetrics({
    required this.sessionRequests,
    required this.totalRequests,
    required this.sessionAudioSeconds,
    required this.totalAudioSeconds,
    required this.lastUpdated,
  });

  /// Returns zeroed initial metrics.
  factory UsageMetrics.empty() {
    return UsageMetrics(
      sessionRequests: 0,
      totalRequests: 0,
      sessionAudioSeconds: 0,
      totalAudioSeconds: 0,
      lastUpdated: DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final int sessionRequests;
  final int totalRequests;
  final double sessionAudioSeconds;
  final double totalAudioSeconds;
  final DateTime lastUpdated;

  /// Returns an updated snapshot adding one request and optional audio seconds.
  UsageMetrics increment({double audioSeconds = 0}) {
    return UsageMetrics(
      sessionRequests: sessionRequests + 1,
      totalRequests: totalRequests + 1,
      sessionAudioSeconds: sessionAudioSeconds + audioSeconds,
      totalAudioSeconds: totalAudioSeconds + audioSeconds,
      lastUpdated: DateTime.now(),
    );
  }

  /// Resets session counters while retaining cumulative totals.
  UsageMetrics resetSession() {
    return UsageMetrics(
      sessionRequests: 0,
      totalRequests: totalRequests,
      sessionAudioSeconds: 0,
      totalAudioSeconds: totalAudioSeconds,
      lastUpdated: DateTime.now(),
    );
  }
}

/// Extensible entitlement model prepared for Phase 2 Managed Backend & plans.
@immutable
class SubscriptionEntitlement {
  /// Creates a [SubscriptionEntitlement].
  const SubscriptionEntitlement({
    required this.planId,
    required this.isManagedGatewayActive,
    required this.isByok,
    this.remainingMinutes,
    this.monthlyQuotaMinutes,
    this.expiresAt,
  });

  /// Default honest v1 entitlement when running BYOK or On-Device.
  factory SubscriptionEntitlement.byokOrLocal({required bool isOnDevice}) {
    return SubscriptionEntitlement(
      planId: isOnDevice ? 'on_device_free' : 'byok_direct',
      isManagedGatewayActive: false,
      isByok: !isOnDevice,
    );
  }

  final String planId;
  final bool isManagedGatewayActive;
  final bool isByok;
  final double? remainingMinutes;
  final double? monthlyQuotaMinutes;
  final DateTime? expiresAt;
}
