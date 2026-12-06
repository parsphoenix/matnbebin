import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../ai_services/pipeline/subtitle_stabilizer.dart';
import '../ai_services/pipeline/wav_encoder.dart';
import '../ai_services/providers/gemini_live_session.dart';
import '../ai_services/providers/gemini_provider.dart';
import '../ai_services/providers/provider_registry.dart';
import '../ai_services/vad/energy_vad_detector.dart';
import '../data/datasources/settings_storage.dart';
import '../domain/entities/app_settings.dart';
import '../domain/entities/enums.dart';
import '../domain/entities/platform_models.dart';
import '../domain/entities/provider_models.dart';
import '../domain/entities/subtitle_models.dart';
import '../domain/repositories/repositories.dart';
import '../domain/services/ai_contracts.dart';
import '../infrastructure/logging/secure_logger.dart';
import '../infrastructure/monitoring/device_resource_monitor.dart';
import 'error_recovery_coordinator.dart';
import 'resource_policy_coordinator.dart';

/// Immutable snapshot of the live subtitle session for Presentation & Status UI.
class SubtitleSessionState {
  const SubtitleSessionState({
    required this.engineState,
    required this.currentCue,
    required this.detectedLanguageCode,
    required this.languageConfidence,
    required this.needsLanguageConfirmation,
    required this.usageMetrics,
    required this.errors,
    required this.capabilities,
    required this.permissions,
    required this.thermalLevel,
    required this.isOffline,
    required this.isOnCellular,
    required this.cellularWarningPending,
    required this.cloudConsentPending,
    required this.pendingAppSwitchPackage,
    required this.pendingAppSwitchLabel,
    required this.entitlement,
    required this.isThrottled,
  });

  factory SubtitleSessionState.initial() {
    return SubtitleSessionState(
      engineState: SubtitleEngineState.stopped,
      currentCue: null,
      detectedLanguageCode: null,
      languageConfidence: 1.0,
      needsLanguageConfirmation: false,
      usageMetrics: UsageMetrics.empty(),
      errors: const [],
      capabilities: null,
      permissions: null,
      thermalLevel: ThermalLevel.nominal,
      isOffline: false,
      isOnCellular: false,
      cellularWarningPending: false,
      cloudConsentPending: false,
      pendingAppSwitchPackage: null,
      pendingAppSwitchLabel: null,
      entitlement: SubscriptionEntitlement.byokOrLocal(isOnDevice: false),
      isThrottled: false,
    );
  }

  final SubtitleEngineState engineState;
  final SubtitleCue? currentCue;
  final String? detectedLanguageCode;
  final double languageConfidence;
  final bool needsLanguageConfirmation;
  final UsageMetrics usageMetrics;
  final List<AppErrorRecord> errors;
  final PlatformCapabilities? capabilities;
  final PermissionSnapshot? permissions;
  final ThermalLevel thermalLevel;
  final bool isOffline;
  final bool isOnCellular;
  final bool cellularWarningPending;
  final bool cloudConsentPending;
  final String? pendingAppSwitchPackage;
  final String? pendingAppSwitchLabel;
  final SubscriptionEntitlement entitlement;
  final bool isThrottled;

  bool get isRunning =>
      engineState == SubtitleEngineState.starting ||
      engineState == SubtitleEngineState.listening ||
      engineState == SubtitleEngineState.processing ||
      engineState == SubtitleEngineState.paused ||
      engineState == SubtitleEngineState.warning;

  SubtitleSessionState copyWith({
    SubtitleEngineState? engineState,
    SubtitleCue? currentCue,
    bool clearCue = false,
    String? detectedLanguageCode,
    double? languageConfidence,
    bool? needsLanguageConfirmation,
    UsageMetrics? usageMetrics,
    List<AppErrorRecord>? errors,
    PlatformCapabilities? capabilities,
    PermissionSnapshot? permissions,
    ThermalLevel? thermalLevel,
    bool? isOffline,
    bool? isOnCellular,
    bool? cellularWarningPending,
    bool? cloudConsentPending,
    String? pendingAppSwitchPackage,
    String? pendingAppSwitchLabel,
    bool clearAppSwitch = false,
    SubscriptionEntitlement? entitlement,
    bool? isThrottled,
  }) {
    return SubtitleSessionState(
      engineState: engineState ?? this.engineState,
      currentCue: clearCue ? null : (currentCue ?? this.currentCue),
      detectedLanguageCode: detectedLanguageCode ?? this.detectedLanguageCode,
      languageConfidence: languageConfidence ?? this.languageConfidence,
      needsLanguageConfirmation:
          needsLanguageConfirmation ?? this.needsLanguageConfirmation,
      usageMetrics: usageMetrics ?? this.usageMetrics,
      errors: errors ?? this.errors,
      capabilities: capabilities ?? this.capabilities,
      permissions: permissions ?? this.permissions,
      thermalLevel: thermalLevel ?? this.thermalLevel,
      isOffline: isOffline ?? this.isOffline,
      isOnCellular: isOnCellular ?? this.isOnCellular,
      cellularWarningPending:
          cellularWarningPending ?? this.cellularWarningPending,
      cloudConsentPending: cloudConsentPending ?? this.cloudConsentPending,
      pendingAppSwitchPackage: clearAppSwitch
          ? null
          : (pendingAppSwitchPackage ?? this.pendingAppSwitchPackage),
      pendingAppSwitchLabel: clearAppSwitch
          ? null
          : (pendingAppSwitchLabel ?? this.pendingAppSwitchLabel),
      entitlement: entitlement ?? this.entitlement,
      isThrottled: isThrottled ?? this.isThrottled,
    );
  }
}

/// Coordinates capture, VAD, STT, language detection, translation, overlay,
/// error recovery, and resource policies.
class SubtitleSessionController {
  SubtitleSessionController({
    required this.settingsReader,
    required this.settingsWriter,
    required this.secretKeys,
    required this.providerConfigs,
    required this.transcripts,
    required this.entitlements,
    required this.platformBridge,
    required this.providerRegistry,
    required this.languageDetector,
    required this.resourceMonitor,
    required this.policyCoordinator,
    required this.errorRecovery,
    required this.settingsStorage,
    required this.logger,
    required this.onStateChanged,
    this.liveWebSocketFactory,
  });

  final AppSettings Function() settingsReader;
  final Future<void> Function(AppSettings updated) settingsWriter;
  final SecretKeyRepository secretKeys;
  final ProviderConfigRepository providerConfigs;
  final TranscriptRepository transcripts;
  final EntitlementRepository entitlements;
  final PlatformBridgeRepository platformBridge;
  final ProviderRegistry providerRegistry;
  final LanguageDetector languageDetector;
  final DeviceResourceMonitor resourceMonitor;
  final ResourcePolicyCoordinator policyCoordinator;
  final ErrorRecoveryCoordinator errorRecovery;
  final SettingsStorage settingsStorage;
  final SecureLogger logger;
  final void Function(SubtitleSessionState nextState) onStateChanged;
  final WebSocketChannelFactory? liveWebSocketFactory;

  static const int _maxBacklogBytes = 64000; // 2.0s @ 16kHz PCM16 mono
  static const int _minUtteranceFlushBytes = 11200; // 350ms minimum utterance
  static const int _overlapTailBytes = 8000; // 250ms acoustic overlap between chunks
  static const int _maxConcurrentRestSlots = 2;

  EnergyVadDetector _vad = EnergyVadDetector();
  final SubtitleStabilizer _stabilizer = SubtitleStabilizer();
  final List<int> _pcmAccumulator = [];
  final List<Uint8List> _preRollFrames = [];

  SubtitleSessionState _state = SubtitleSessionState.initial();
  StreamSubscription<Uint8List>? _pcmSub;
  StreamSubscription<NativePlatformEvent>? _nativeSub;
  StreamSubscription<ConnectivityBatterySnapshot>? _resourceSub;
  GeminiLiveSpeechSession? _liveSession;

  String _sessionId = '';
  int _sequenceCounter = 0;
  int _highestDisplayedSeq = 0;
  int _inFlightCount = 0;
  int _rollingLatencyMs = 0;
  double _livePendingAudioSec = 0.0;
  DateTime _lastInferenceAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastSpeechDetectedAt = DateTime.now();
  bool _drmWarningEmitted = false;
  bool _userManuallyPaused = false;
  bool _pausedByPlaybackMonitor = false;
  bool _liveSessionActive = false;
  bool _liveHadSpeechLastFrame = false;
  bool _liveSilenceEndedSent = false;
  bool _handledByNativeServiceEngine = false;
  bool _initialized = false;

  SubtitleSessionState get state => _state;

  void _emit(SubtitleSessionState next) {
    _state = next;
    onStateChanged(next);
  }

  /// Loads initial platform capabilities, permissions, metrics, and crash state.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final settings = settingsReader();
    final isFa = _isPersianUi(settings);

    final cumulative = await settingsStorage.loadCumulativeUsage();
    final crashedPreviously =
        await settingsStorage.consumeActiveSessionCrashSentinel();

    PlatformCapabilities? caps;
    PermissionSnapshot? perms;
    try {
      caps = await platformBridge.getCapabilities();
      perms = await platformBridge.getPermissionStatus();
    } catch (e) {
      logger.warning('Session', 'Initial native query skipped: $e');
    }

    final initialNet = await resourceMonitor.start();
    final entitlement = await entitlements.getCurrentEntitlement(
      isOnDevice: settings.aiMode == AiProcessingMode.onDevice,
    );

    final initialErrors = <AppErrorRecord>[
      if (crashedPreviously)
        errorRecovery.buildRecord(
          category: MatnbebinErrorCategory.unexpectedCrashRecovery,
          isPersian: isFa,
        ),
    ];

    _emit(
      _state.copyWith(
        usageMetrics: cumulative,
        capabilities: caps,
        permissions: perms,
        isOffline: initialNet.isOffline,
        isOnCellular: initialNet.isOnCellular,
        entitlement: entitlement,
        errors: initialErrors,
      ),
    );

    _resourceSub = resourceMonitor.stream.listen(_onResourceTelemetry);
    _nativeSub = platformBridge.eventsStream.listen(_onNativeEvent);
    await syncActivationMode(settings.activationMode);
  }

  /// Enables or disables passive OS playback state watching matching [mode].
  Future<void> syncActivationMode(ActivationMode mode) async {
    try {
      await platformBridge.setAutoStartMonitoring(
        mode == ActivationMode.autoSupportedApps,
      );
    } catch (_) {}
  }

  /// Refreshes capabilities and permission snapshot after user visits OS Settings.
  Future<void> refreshCapabilitiesAndPermissions() async {
    try {
      final caps = await platformBridge.getCapabilities();
      final perms = await platformBridge.getPermissionStatus();
      _emit(_state.copyWith(capabilities: caps, permissions: perms));
    } catch (e) {
      logger.warning('Session', 'Failed to refresh native state: $e');
    }
  }

  /// Starts the live subtitle session after checking consent, connectivity, and keys.
  Future<void> startSession({bool bypassConsentPrompt = false}) async {
    final settings = settingsReader();
    final isFa = _isPersianUi(settings);

    if (settings.activationMode == ActivationMode.completelyOff) {
      await settingsWriter(
        settings.copyWith(activationMode: ActivationMode.manual),
      );
    }

    // Privacy by Design gate before transmitting any audio to Cloud AI.
    if (settings.aiMode == AiProcessingMode.cloud &&
        !settings.cloudAudioConsentAccepted &&
        !bypassConsentPrompt) {
      _emit(_state.copyWith(cloudConsentPending: true));
      return;
    }

    if (settings.aiMode == AiProcessingMode.cloud && _state.isOffline) {
      _pushError(
        errorRecovery.buildRecord(
          category: MatnbebinErrorCategory.offline,
          isPersian: isFa,
        ),
      );
      _emit(_state.copyWith(engineState: SubtitleEngineState.error));
      return;
    }

    ProviderConfig? nativeCfg;
    String? nativeKey;
    if (settings.aiMode == AiProcessingMode.cloud) {
      final speechProviderType = settings.activeSpeechProvider;
      final configs = await providerConfigs.loadAll();
      nativeCfg = configs[speechProviderType] ??
          ProviderConfig.defaultCatalog()[speechProviderType];
      nativeKey = nativeCfg?.authMode == ProviderAuthMode.managedBackendToken
          ? await secretKeys.readManagedBackendToken()
          : await secretKeys.readApiKey(speechProviderType);
      if (nativeKey == null || nativeKey.trim().isEmpty) {
        _pushError(
          errorRecovery.buildRecord(
            category: MatnbebinErrorCategory.apiAuth,
            technicalDetail: 'Missing API key for ${speechProviderType.name}',
            isPersian: isFa,
          ),
        );
        _emit(_state.copyWith(engineState: SubtitleEngineState.error));
        return;
      }
    }

    _emit(
      _state.copyWith(
        engineState: SubtitleEngineState.starting,
        cloudConsentPending: false,
      ),
    );

    _vad = EnergyVadDetector.forSourceMode(settings.audioSourceMode);
    _stabilizer.reset();
    _pcmAccumulator.clear();
    _preRollFrames.clear();
    _drmWarningEmitted = false;
    _userManuallyPaused = false;
    _pausedByPlaybackMonitor = false;
    _liveSessionActive = false;
    _liveHadSpeechLastFrame = false;
    _liveSilenceEndedSent = false;
    _handledByNativeServiceEngine = false;
    _livePendingAudioSec = 0.0;
    _inFlightCount = 0;
    _sequenceCounter = 0;
    _highestDisplayedSeq = 0;
    _rollingLatencyMs = 0;
    _sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    await _liveSession?.close();
    _liveSession = null;

    final startPolicy = policyCoordinator.evaluate(
      settings: settings,
      thermalLevel: _state.thermalLevel,
      systemLowPower: false,
      availableMemoryMb: 1024,
    );

    try {
      final started = await platformBridge.startAudioCapture(
        sourceMode: settings.audioSourceMode,
        preferredLanguageCode: settings.speechSourceLanguage == 'auto'
            ? null
            : settings.speechSourceLanguage,
        preferOnDeviceSpeech: settings.aiMode == AiProcessingMode.onDevice,
        providerType: nativeCfg?.type.name,
        apiKey: nativeKey,
        endpointUrl: nativeCfg?.endpointUrl,
        speechModel: nativeCfg?.speechModel,
        translationModel: nativeCfg?.translationModel,
        targetLanguageCode: settings.targetLanguageCode,
        outputMode: settings.outputMode.name,
        qualityTier: startPolicy.effectiveQualityTier.name,
        translationStyle: settings.translationStyle.name,
        censorProfanity: settings.censorProfanity,
        maxLines: settings.subtitleStyle.maxLines,
      );

      if (!started) {
        _pushError(
          errorRecovery.buildRecord(
            category: MatnbebinErrorCategory.permissionDenied,
            technicalDetail:
                'Android AudioRecord/MediaProjection requires both Audio Capture (RECORD_AUDIO) and Screen Cast approval.',
            isPersian: isFa,
          ),
        );
        _emit(_state.copyWith(engineState: SubtitleEngineState.error));
        return;
      }

      await settingsStorage.setActiveSessionCrashSentinel(true);

      final caps = _state.capabilities ?? await platformBridge.getCapabilities();
      final perms = await platformBridge.getPermissionStatus();
      final isTargetRtl =
          SupportedLanguages.byCode(settings.targetLanguageCode).isRtl;

      if (caps.supportsOverlay && perms.overlayGranted) {
        await platformBridge.showOverlay(
          settings.subtitleStyle,
          isRtl: isTargetRtl,
        );
      } else if (caps.supportsPipSubtitles) {
        await platformBridge.startIosPipSubtitles(
          settings.subtitleStyle,
          isRtl: isTargetRtl,
        );
      }

      if (settings.aiMode == AiProcessingMode.onDevice &&
          caps.supportsOnDeviceSpeech) {
        await platformBridge.startOnDeviceSpeech(
          settings.speechSourceLanguage == 'auto'
              ? null
              : settings.speechSourceLanguage,
        );
      } else {
        final sttProvider =
            providerRegistry.speechFor(settings.activeSpeechProvider);
        _handledByNativeServiceEngine = !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android &&
            caps.supportsOverlay &&
            settings.aiMode == AiProcessingMode.cloud &&
            settings.activeSpeechProvider == ProviderType.gemini &&
            sttProvider is GeminiSpeechProvider &&
            liveWebSocketFactory == null;

        if (!_handledByNativeServiceEngine) {
          await _startLiveSessionIfEligible(settings);
          await _pcmSub?.cancel();
          _pcmSub = platformBridge.pcmAudioStream.listen(
            _onPcmFrame,
            onError: (Object err) {
              _pushError(errorRecovery.fromException(err, isPersian: isFa));
            },
          );
        }
      }

      _emit(
        _state.copyWith(
          engineState: SubtitleEngineState.listening,
          usageMetrics: _state.usageMetrics.resetSession(),
          capabilities: caps,
          permissions: perms,
        ),
      );
    } catch (e) {
      _pushError(errorRecovery.fromException(e, isPersian: isFa));
      _emit(_state.copyWith(engineState: SubtitleEngineState.error));
    }
  }

  /// Accepts Cloud consent and immediately starts the session.
  Future<void> acceptCloudConsentAndStart() async {
    final current = settingsReader();
    await settingsWriter(current.copyWith(cloudAudioConsentAccepted: true));
    _emit(_state.copyWith(cloudConsentPending: false));
    await startSession(bypassConsentPrompt: true);
  }

  /// Switches to On-Device AI from the Cloud consent dialog.
  Future<void> declineCloudConsentAndUseOnDevice() async {
    final current = settingsReader();
    await settingsWriter(
      current.copyWith(
        aiMode: AiProcessingMode.onDevice,
        activeSpeechProvider: ProviderType.onDeviceNative,
        activeTranslationProvider: ProviderType.mlKitOffline,
      ),
    );
    _emit(_state.copyWith(cloudConsentPending: false));
  }

  /// Pauses processing while preserving the last subtitle cue on screen.
  Future<void> pauseSession({bool byPlaybackMonitor = false}) async {
    if (!_state.isRunning || _state.engineState == SubtitleEngineState.paused) {
      return;
    }
    _userManuallyPaused = !byPlaybackMonitor;
    _pausedByPlaybackMonitor = byPlaybackMonitor;
    _liveSession?.signalAudioPause();
    _preRollFrames.clear();
    if (_pcmAccumulator.length < _minUtteranceFlushBytes) {
      _pcmAccumulator.clear();
    }
    try {
      await platformBridge.pauseAudioCapture();
    } catch (_) {}
    final pausedCue = _state.currentCue?.copyWith(isPaused: true);
    _emit(
      _state.copyWith(
        engineState: SubtitleEngineState.paused,
        currentCue: pausedCue,
      ),
    );
    final settings = settingsReader();
    await _pushSubtitleToNativeDisplays(
      pausedCue ??
          SubtitleCue(
            sequenceId: 0,
            originalText: '',
            translatedText: '',
            detectedLanguageCode: settings.speechSourceLanguage,
            languageConfidence: 1.0,
            targetLanguageCode: settings.targetLanguageCode,
            isFinal: false,
            isPaused: true,
            timestamp: DateTime.now(),
          ),
      statusBadge: 'paused',
    );
  }

  /// Resumes processing from a paused state.
  Future<void> resumeSession() async {
    if (_state.engineState != SubtitleEngineState.paused) return;
    _userManuallyPaused = false;
    _pausedByPlaybackMonitor = false;
    _lastSpeechDetectedAt = DateTime.now();
    try {
      await platformBridge.resumeAudioCapture();
    } catch (_) {}
    final resumedCue = _state.currentCue?.copyWith(isPaused: false);
    _emit(
      _state.copyWith(
        engineState: SubtitleEngineState.listening,
        currentCue: resumedCue,
      ),
    );
    final settings = settingsReader();
    await _pushSubtitleToNativeDisplays(
      resumedCue ??
          SubtitleCue(
            sequenceId: 0,
            originalText: '',
            translatedText: '',
            detectedLanguageCode: settings.speechSourceLanguage,
            languageConfidence: 1.0,
            targetLanguageCode: settings.targetLanguageCode,
            isFinal: false,
            isPaused: false,
            timestamp: DateTime.now(),
          ),
      statusBadge: 'listening',
    );
  }

  /// Stops capture, overlays, PiP, and resets crash sentinel cleanly.
  Future<void> stopSession() async {
    if (_state.engineState == SubtitleEngineState.stopped) return;
    _userManuallyPaused = false;
    _pausedByPlaybackMonitor = false;
    _handledByNativeServiceEngine = false;
    _emit(
      _state.copyWith(
        engineState: SubtitleEngineState.stopped,
        clearAppSwitch: true,
        cellularWarningPending: false,
      ),
    );

    await _pcmSub?.cancel();
    _pcmSub = null;
    await _liveSession?.close();
    _liveSession = null;
    _liveSessionActive = false;
    _pcmAccumulator.clear();
    _preRollFrames.clear();
    _inFlightCount = 0;

    try {
      await platformBridge.stopOnDeviceSpeech();
    } catch (_) {}
    try {
      await platformBridge.stopAudioCapture();
    } catch (_) {}
    try {
      await platformBridge.hideOverlay();
    } catch (_) {}
    try {
      await platformBridge.stopIosPipSubtitles();
    } catch (_) {}

    await settingsStorage.setActiveSessionCrashSentinel(false);
    await settingsStorage.saveCumulativeUsage(_state.usageMetrics);
  }

  /// Responds to the app-switch confirmation prompt.
  Future<void> respondToAppSwitch(String decision) async {
    _emit(_state.copyWith(clearAppSwitch: true));
    if (decision == 'accept') {
      if (_state.engineState == SubtitleEngineState.paused) {
        await resumeSession();
      }
    } else if (decision == 'decline') {
      await pauseSession();
    } else if (decision == 'turnOffAll') {
      final current = settingsReader();
      await settingsWriter(
        current.copyWith(activationMode: ActivationMode.completelyOff),
      );
      await stopSession();
    }
  }

  /// Applies updated subtitle appearance settings immediately to live overlay.
  Future<void> syncStyleToOverlay(SubtitleStyleConfig style) async {
    final settings = settingsReader();
    final isRtl = SupportedLanguages.byCode(settings.targetLanguageCode).isRtl;
    try {
      await platformBridge.updateOverlayConfig(style, isRtl: isRtl);
    } catch (_) {}
  }

  /// Manually confirms the spoken language after low-confidence detection.
  Future<void> confirmSpokenLanguage(String languageCode) async {
    final current = settingsReader();
    await settingsWriter(current.copyWith(speechSourceLanguage: languageCode));
    _emit(
      _state.copyWith(
        detectedLanguageCode: languageCode,
        languageConfidence: 1.0,
        needsLanguageConfirmation: false,
      ),
    );
  }

  /// Dismisses cellular mobile-data warning while continuing processing.
  void dismissCellularWarning() {
    _emit(_state.copyWith(cellularWarningPending: false));
  }

  void clearErrors() {
    _emit(_state.copyWith(errors: const []));
  }

  Future<void> _onPcmFrame(Uint8List frame) async {
    if (_state.engineState == SubtitleEngineState.paused ||
        _state.engineState == SubtitleEngineState.stopped) {
      return;
    }

    final settings = settingsReader();
    final isFa = _isPersianUi(settings);
    final policy = policyCoordinator.evaluate(
      settings: settings,
      thermalLevel: _state.thermalLevel,
      systemLowPower: false,
      availableMemoryMb: 1024,
      rollingLatencyMs: _rollingLatencyMs,
      isOnCellular: _state.isOnCellular,
    );

    if (policy.isThrottled != _state.isThrottled) {
      _emit(_state.copyWith(isThrottled: policy.isThrottled));
    }

    final vad = _vad.evaluatePcm16(frame);
    if (!vad.isAllZeroSilence) {
      _drmWarningEmitted = false;
    } else if (_vad.consecutiveZeroFrames >= 180 && !_drmWarningEmitted) {
      _drmWarningEmitted = true;
      _pushError(
        errorRecovery.buildRecord(
          category: MatnbebinErrorCategory.noAudio,
          technicalDetail: '18s of continuous zeroed playback frames',
          isPersian: isFa,
        ),
      );
    }

    final normalizedFrame =
        vad.isAllZeroSilence ? frame : WavEncoder.normalizePcm16Agc(frame);

    if (_liveSessionActive && _liveSession != null) {
      if (vad.hasSpeech) {
        _lastSpeechDetectedAt = DateTime.now();
        _liveSilenceEndedSent = false;
        if (!_liveHadSpeechLastFrame && _preRollFrames.isNotEmpty) {
          for (final pre in _preRollFrames) {
            _liveSession!.sendPcmFrame(WavEncoder.normalizePcm16Agc(pre));
            _livePendingAudioSec += WavEncoder.durationSeconds(pre.length);
          }
          _preRollFrames.clear();
        }
        _liveSession!.sendPcmFrame(normalizedFrame);
        _livePendingAudioSec +=
            WavEncoder.durationSeconds(normalizedFrame.length);
        _liveHadSpeechLastFrame = true;
      } else {
        _preRollFrames.add(frame);
        if (_preRollFrames.length > 2) {
          _preRollFrames.removeAt(0);
        }
        _liveHadSpeechLastFrame = false;
        final silenceMs =
            DateTime.now().difference(_lastSpeechDetectedAt).inMilliseconds;
        if (silenceMs <= 900 && !vad.isAllZeroSilence) {
          _liveSession!.sendPcmFrame(normalizedFrame);
          _livePendingAudioSec +=
              WavEncoder.durationSeconds(normalizedFrame.length);
        } else if (!_liveSilenceEndedSent) {
          _liveSilenceEndedSent = true;
          _liveSession!.signalAudioPause();
        }
      }
      if (_livePendingAudioSec >= 2.0) {
        final metrics =
            _state.usageMetrics.increment(audioSeconds: _livePendingAudioSec);
        _livePendingAudioSec = 0.0;
        _emit(_state.copyWith(usageMetrics: metrics));
      }
      return;
    }

    if (vad.hasSpeech) {
      _lastSpeechDetectedAt = DateTime.now();
      if (_pcmAccumulator.isEmpty && _preRollFrames.isNotEmpty) {
        for (final pre in _preRollFrames) {
          _pcmAccumulator.addAll(WavEncoder.normalizePcm16Agc(pre));
        }
        _preRollFrames.clear();
      }
      _pcmAccumulator.addAll(normalizedFrame);
    } else {
      final silenceMs =
          DateTime.now().difference(_lastSpeechDetectedAt).inMilliseconds;
      if (silenceMs > policy.silencePauseThresholdMs &&
          _pcmAccumulator.isEmpty) {
        _preRollFrames.add(frame);
        if (_preRollFrames.length > 2) {
          _preRollFrames.removeAt(0);
        }
        if (_state.engineState == SubtitleEngineState.processing &&
            _inFlightCount == 0) {
          _emit(_state.copyWith(engineState: SubtitleEngineState.listening));
        }
        return;
      }
      if (_pcmAccumulator.isNotEmpty) {
        _pcmAccumulator.addAll(normalizedFrame);
      }
    }

    if (_pcmAccumulator.length > _maxBacklogBytes) {
      final excess = _pcmAccumulator.length - _maxBacklogBytes;
      final aligned = excess - (excess % 2);
      if (aligned > 0) {
        _pcmAccumulator.removeRange(0, aligned);
      }
    }

    // 16kHz * 2 bytes/sample = 32 bytes/ms.
    final requiredBytes = policy.chunkDurationMs * 32;
    final silenceMs =
        DateTime.now().difference(_lastSpeechDetectedAt).inMilliseconds;
    final fullChunkReady = _pcmAccumulator.length >= requiredBytes;
    final endOfUtteranceFlush =
        _pcmAccumulator.length >= _minUtteranceFlushBytes &&
            silenceMs >= policy.silencePauseThresholdMs;

    final elapsedSinceLast =
        DateTime.now().difference(_lastInferenceAt).inMilliseconds;
    if ((!fullChunkReady && !endOfUtteranceFlush) ||
        elapsedSinceLast < policy.minInferenceIntervalMs ||
        _inFlightCount >= _maxConcurrentRestSlots) {
      return;
    }

    final chunk = Uint8List.fromList(_pcmAccumulator);
    if (!endOfUtteranceFlush && _pcmAccumulator.length > _overlapTailBytes * 2) {
      final tail = _pcmAccumulator.sublist(
        _pcmAccumulator.length - _overlapTailBytes,
      );
      _pcmAccumulator
        ..clear()
        ..addAll(tail);
    } else {
      _pcmAccumulator.clear();
    }

    _inFlightCount++;
    _lastInferenceAt = DateTime.now();
    _emit(_state.copyWith(engineState: SubtitleEngineState.processing));

    unawaited(_dispatchRestChunk(chunk, settings, policy, isFa));
  }

  Future<void> _dispatchRestChunk(
    Uint8List chunk,
    AppSettings settings,
    EffectiveProcessingPolicy policy,
    bool isFa,
  ) async {
    try {
      await _processAudioChunk(chunk, settings, policy);
    } catch (e) {
      _pushError(errorRecovery.fromException(e, isPersian: isFa));
    } finally {
      if (_inFlightCount > 0) _inFlightCount--;
      if (_inFlightCount == 0 &&
          _state.engineState == SubtitleEngineState.processing) {
        _emit(_state.copyWith(engineState: SubtitleEngineState.listening));
      }
    }
  }

  Future<void> _startLiveSessionIfEligible(AppSettings settings) async {
    if (settings.aiMode != AiProcessingMode.cloud ||
        settings.activeSpeechProvider != ProviderType.gemini) {
      return;
    }
    final needsTranslation =
        settings.outputMode != SubtitleOutputMode.original &&
            settings.targetLanguageCode != settings.speechSourceLanguage;
    if (needsTranslation) return;

    final sttProvider = providerRegistry.speechFor(ProviderType.gemini);
    if (sttProvider is! GeminiSpeechProvider && liveWebSocketFactory == null) {
      return;
    }

    final configs = await providerConfigs.loadAll();
    final cfg = configs[ProviderType.gemini] ??
        ProviderConfig.defaultCatalog()[ProviderType.gemini]!;
    if (!cfg.endpointUrl.contains('generativelanguage.googleapis.com')) return;

    final modelId = cfg.speechModel.trim();
    final useLive = modelId.endsWith('-live');
    if (!useLive) return;

    final key = await _resolveSecret(cfg);
    if (key == null || key.trim().isEmpty) return;

    final session = GeminiLiveSpeechSession(
      endpointUrl: cfg.endpointUrl,
      apiKey: key,
      model: 'gemini-3.5-transcribe-live',
      preferredLanguageCode: settings.speechSourceLanguage,
      onTranscript: _onLiveTranscript,
      onFallbackNeeded: _onLiveFallback,
      channelFactory: liveWebSocketFactory,
    );
    _liveSession = session;
    _liveSessionActive = true;
    unawaited(session.connect());
  }

  void _onLiveFallback(String reason) {
    if (!_liveSessionActive) return;
    logger.warning(
      'Session',
      'Live WebSocket falling back to fast concurrent REST: $reason',
    );
    _liveSessionActive = false;
    unawaited(_liveSession?.close());
    _liveSession = null;
  }

  Future<void> _onLiveTranscript(GeminiLiveTranscriptEvent evt) async {
    if (!_state.isRunning ||
        _state.engineState == SubtitleEngineState.paused ||
        !_liveSessionActive) {
      return;
    }
    final settings = settingsReader();
    final formatted = _stabilizer.accumulateRolling(
          evt.text,
          isFinal: evt.isFinal,
          maxLines: settings.subtitleStyle.maxLines,
        ) ??
        SubtitleStabilizer.clampForLines(
          evt.text,
          maxLines: settings.subtitleStyle.maxLines,
        );
    if (formatted.isEmpty) return;

    final seq = ++_sequenceCounter;
    final cue = SubtitleCue(
      sequenceId: seq,
      originalText: formatted,
      translatedText: formatted,
      detectedLanguageCode: evt.languageCode,
      languageConfidence: 0.95,
      targetLanguageCode: settings.targetLanguageCode,
      isFinal: evt.isFinal,
      isPaused: false,
      timestamp: DateTime.now(),
    );

    if (!_stabilizer.shouldEmitCue(cue)) return;
    _highestDisplayedSeq = seq;

    if (evt.isFinal && _livePendingAudioSec > 0) {
      final metrics =
          _state.usageMetrics.increment(audioSeconds: _livePendingAudioSec);
      _livePendingAudioSec = 0.0;
      _emit(_state.copyWith(usageMetrics: metrics));
      await settingsStorage.saveCumulativeUsage(metrics);
    }

    _emit(
      _state.copyWith(
        currentCue: cue,
        detectedLanguageCode: evt.languageCode,
        languageConfidence: 0.95,
        needsLanguageConfirmation: false,
      ),
    );
    await _pushSubtitleToNativeDisplays(cue, statusBadge: 'listening');

    if (evt.isFinal && settings.transcriptSavingEnabled) {
      await _persistTranscriptIfEnabled(cue, settings);
    }
  }

  Future<void> _processAudioChunk(
    Uint8List chunk,
    AppSettings settings,
    EffectiveProcessingPolicy policy,
  ) async {
    final configs = await providerConfigs.loadAll();
    final speechType = settings.activeSpeechProvider;
    final speechCfg = configs[speechType] ??
        ProviderConfig.defaultCatalog()[speechType]!;
    final speechKey = await _resolveSecret(speechCfg);

    final seq = ++_sequenceCounter;
    final sttProvider = providerRegistry.speechFor(speechType);
    final payloadBytes =
        policy.useCompactAudio8k ? WavEncoder.downsample16kTo8k(chunk) : chunk;
    final sampleRateHz = policy.useCompactAudio8k ? 8000 : 16000;

    final sw = Stopwatch()..start();
    final useSingleHopGemini = settings.aiMode == AiProcessingMode.cloud &&
        speechType == ProviderType.gemini &&
        settings.activeTranslationProvider == ProviderType.gemini &&
        settings.outputMode != SubtitleOutputMode.original &&
        sttProvider is GeminiSpeechProvider;

    if (useSingleHopGemini) {
      final combined = await sttProvider.transcribeAndTranslateChunk(
        SpeechRecognitionRequest(
          pcm16MonoBytes: payloadBytes,
          sampleRateHz: sampleRateHz,
          sequenceId: seq,
          qualityTier: policy.effectiveQualityTier,
          preferredLanguageCode: settings.speechSourceLanguage == 'auto'
              ? null
              : settings.speechSourceLanguage,
          allowAutoDetect: settings.speechSourceLanguage == 'auto',
        ),
        config: speechCfg,
        apiKeyOrToken: speechKey,
        targetLanguageCode: settings.targetLanguageCode,
        style: settings.translationStyle,
        censorProfanity: settings.censorProfanity,
        recentContext: _stabilizer.recentContext,
      );
      sw.stop();
      _updateRollingLatency(sw.elapsedMilliseconds);

      final updatedMetrics = _state.usageMetrics.increment(
        audioSeconds: combined.audioDurationSeconds,
      );
      _emit(_state.copyWith(usageMetrics: updatedMetrics));
      await settingsStorage.saveCumulativeUsage(updatedMetrics);

      await _emitStabilizedCue(
        rawOriginal: combined.originalText,
        rawTranslated: combined.translatedText,
        languageCode: combined.detectedLanguageCode,
        languageConfidence: combined.languageConfidence,
        isFinal: true,
        sequenceId: seq,
        settings: settings,
      );
      return;
    }

    final sttResult = await sttProvider.transcribeChunk(
      SpeechRecognitionRequest(
        pcm16MonoBytes: payloadBytes,
        sampleRateHz: sampleRateHz,
        sequenceId: seq,
        qualityTier: policy.effectiveQualityTier,
        preferredLanguageCode: settings.speechSourceLanguage == 'auto'
            ? null
            : settings.speechSourceLanguage,
        allowAutoDetect: settings.speechSourceLanguage == 'auto',
      ),
      config: speechCfg,
      apiKeyOrToken: speechKey,
    );
    sw.stop();
    _updateRollingLatency(sw.elapsedMilliseconds);

    final updatedMetrics =
        _state.usageMetrics.increment(audioSeconds: sttResult.audioDurationSeconds);
    _emit(_state.copyWith(usageMetrics: updatedMetrics));
    await settingsStorage.saveCumulativeUsage(updatedMetrics);

    await _handleRecognizedText(
      rawText: sttResult.text,
      asrLanguageCode: sttResult.detectedLanguageCode,
      asrConfidence: sttResult.languageConfidence,
      isFinal: sttResult.isFinal,
      sequenceId: seq,
      settings: settings,
      policy: policy,
      configs: configs,
    );
  }

  void _updateRollingLatency(int elapsedMs) {
    _rollingLatencyMs = _rollingLatencyMs == 0
        ? elapsedMs
        : ((_rollingLatencyMs * 0.6) + (elapsedMs * 0.4)).round();
  }

  Future<void> _emitStabilizedCue({
    required String rawOriginal,
    required String rawTranslated,
    required String languageCode,
    required double languageConfidence,
    required bool isFinal,
    required int sequenceId,
    required AppSettings settings,
  }) async {
    final rolledOriginal = _stabilizer.accumulateRolling(
      rawOriginal,
      isFinal: isFinal,
      maxLines: settings.subtitleStyle.maxLines,
    );
    if (rolledOriginal == null || rolledOriginal.isEmpty) return;

    final maxLines = settings.subtitleStyle.maxLines;
    final formattedOriginal = rolledOriginal;
    final formattedTranslated = SubtitleStabilizer.clampForLines(
      rawTranslated.trim().isEmpty ? rolledOriginal : rawTranslated,
      maxLines: maxLines,
    );

    final cue = SubtitleCue(
      sequenceId: sequenceId,
      originalText: formattedOriginal,
      translatedText: formattedTranslated,
      detectedLanguageCode: languageCode,
      languageConfidence: languageConfidence,
      targetLanguageCode: settings.targetLanguageCode,
      isFinal: isFinal,
      isPaused: false,
      timestamp: DateTime.now(),
    );

    if (sequenceId < _highestDisplayedSeq) return;
    if (!_stabilizer.shouldEmitCue(cue)) return;
    _highestDisplayedSeq = sequenceId;

    _emit(
      _state.copyWith(
        currentCue: cue,
        detectedLanguageCode: languageCode,
        languageConfidence: languageConfidence,
        needsLanguageConfirmation: languageConfidence < 0.65,
      ),
    );

    await _pushSubtitleToNativeDisplays(cue, statusBadge: 'listening');

    if (isFinal && settings.transcriptSavingEnabled) {
      await _persistTranscriptIfEnabled(cue, settings);
    }
  }

  Future<void> _handleRecognizedText({
    required String rawText,
    required String? asrLanguageCode,
    required double asrConfidence,
    required bool isFinal,
    required int sequenceId,
    required AppSettings settings,
    required EffectiveProcessingPolicy policy,
    required Map<ProviderType, ProviderConfig> configs,
  }) async {
    final cleanOriginal = _stabilizer.deduplicateSegment(
      rawText,
      isFinal: isFinal,
    );
    if (cleanOriginal == null || cleanOriginal.isEmpty) return;

    final langOutcome = settings.speechSourceLanguage == 'auto'
        ? await languageDetector.detectLanguage(
            cleanOriginal,
            asrLanguageHint: asrLanguageCode,
            asrConfidence: asrConfidence,
          )
        : LanguageDetectionOutcome(
            languageCode: settings.speechSourceLanguage,
            confidence: 1.0,
            needsUserConfirmation: false,
          );

    var translatedText = cleanOriginal;
    final needsTranslation =
        settings.outputMode != SubtitleOutputMode.original &&
            langOutcome.languageCode != settings.targetLanguageCode;

    if (needsTranslation) {
      final transType = settings.aiMode == AiProcessingMode.onDevice
          ? ProviderType.mlKitOffline
          : settings.activeTranslationProvider;
      final transCfg = configs[transType] ??
          ProviderConfig.defaultCatalog()[transType]!;
      final transKey = await _resolveSecret(transCfg);
      final translator = providerRegistry.translationFor(transType);

      final result = await translator.translate(
        TranslationRequest(
          text: cleanOriginal,
          sourceLanguageCode: langOutcome.languageCode,
          targetLanguageCode: settings.targetLanguageCode,
          style: settings.translationStyle,
          censorProfanity: settings.censorProfanity,
          qualityTier: policy.effectiveQualityTier,
          recentContext: _stabilizer.recentContext,
        ),
        config: transCfg,
        apiKeyOrToken: transKey,
      );
      translatedText = result.translatedText;
    }

    final maxLines = settings.subtitleStyle.maxLines;
    final rolledOriginal = _stabilizer.accumulateRolling(
          cleanOriginal,
          isFinal: false,
          maxLines: maxLines,
        ) ??
        SubtitleStabilizer.clampForLines(cleanOriginal, maxLines: maxLines);
    final formattedOriginal = rolledOriginal;
    final formattedTranslated =
        SubtitleStabilizer.clampForLines(translatedText, maxLines: maxLines);

    final cue = SubtitleCue(
      sequenceId: sequenceId,
      originalText: formattedOriginal,
      translatedText: formattedTranslated,
      detectedLanguageCode: langOutcome.languageCode,
      languageConfidence: langOutcome.confidence,
      targetLanguageCode: settings.targetLanguageCode,
      isFinal: isFinal,
      isPaused: false,
      timestamp: DateTime.now(),
    );

    if (sequenceId < _highestDisplayedSeq) return;
    if (!_stabilizer.shouldEmitCue(cue)) return;
    _highestDisplayedSeq = sequenceId;

    _emit(
      _state.copyWith(
        currentCue: cue,
        detectedLanguageCode: langOutcome.languageCode,
        languageConfidence: langOutcome.confidence,
        needsLanguageConfirmation: langOutcome.needsUserConfirmation,
      ),
    );

    await _pushSubtitleToNativeDisplays(cue, statusBadge: 'listening');

    if (isFinal && settings.transcriptSavingEnabled) {
      await _persistTranscriptIfEnabled(cue, settings);
    }
  }

  Future<void> _persistTranscriptIfEnabled(
    SubtitleCue cue,
    AppSettings settings,
  ) async {
    final saveOriginal = settings.transcriptSaveMode == TranscriptSaveMode.original ||
        settings.transcriptSaveMode == TranscriptSaveMode.both;
    final saveTranslated =
        settings.transcriptSaveMode == TranscriptSaveMode.translated ||
            settings.transcriptSaveMode == TranscriptSaveMode.both;

    await transcripts.insert(
      TranscriptEntry(
        sessionId: _sessionId,
        originalText: saveOriginal ? cue.originalText : '',
        translatedText: saveTranslated ? cue.translatedText : '',
        sourceLanguageCode: cue.detectedLanguageCode,
        targetLanguageCode: cue.targetLanguageCode,
        providerName: settings.activeSpeechProvider.name,
        createdAt: cue.timestamp,
      ),
    );
  }

  Future<void> _pushSubtitleToNativeDisplays(
    SubtitleCue cue, {
    required String statusBadge,
  }) async {
    final settings = settingsReader();
    final caps = _state.capabilities;
    final perms = _state.permissions;
    if (caps != null && caps.supportsOverlay && (perms?.overlayGranted ?? false)) {
      await platformBridge.updateOverlaySubtitle(
        cue,
        outputMode: settings.outputMode,
        statusBadge: statusBadge,
      );
    }
    if (caps != null && (caps.supportsPipSubtitles || caps.supportsLiveActivity)) {
      await platformBridge.updateIosLiveActivity(
        cue,
        outputMode: settings.outputMode,
        statusBadge: statusBadge,
      );
    }
  }

  Future<String?> _resolveSecret(ProviderConfig cfg) async {
    if (cfg.authMode == ProviderAuthMode.onDevice) return null;
    if (cfg.authMode == ProviderAuthMode.managedBackendToken) {
      return secretKeys.readManagedBackendToken();
    }
    return secretKeys.readApiKey(cfg.type);
  }

  void _onResourceTelemetry(ConnectivityBatterySnapshot snap) {
    final settings = settingsReader();
    final isFa = _isPersianUi(settings);
    final warnCellular = settings.warnOnCellular &&
        snap.switchedToCellular &&
        _state.isRunning &&
        settings.aiMode == AiProcessingMode.cloud;

    if (warnCellular) {
      _pushError(
        errorRecovery.buildRecord(
          category: MatnbebinErrorCategory.cellularSwitch,
          isPersian: isFa,
        ),
      );
    }
    if (snap.isOffline && _state.isRunning && settings.aiMode == AiProcessingMode.cloud) {
      _pushError(
        errorRecovery.buildRecord(
          category: MatnbebinErrorCategory.offline,
          isPersian: isFa,
        ),
      );
    }
    _emit(
      _state.copyWith(
        isOffline: snap.isOffline,
        isOnCellular: snap.isOnCellular,
        cellularWarningPending:
            warnCellular ? true : _state.cellularWarningPending,
      ),
    );
  }

  Future<void> _onNativeEvent(NativePlatformEvent event) async {
    final settings = settingsReader();
    final isFa = _isPersianUi(settings);

    switch (event) {
      case PlaybackStateChangedEvent(:final isPlaying):
        if (!isPlaying &&
            _state.isRunning &&
            _state.engineState != SubtitleEngineState.paused &&
            !_userManuallyPaused) {
          await pauseSession(byPlaybackMonitor: true);
        } else if (isPlaying &&
            _state.engineState == SubtitleEngineState.paused &&
            _pausedByPlaybackMonitor) {
          await resumeSession();
        } else if (isPlaying &&
            _state.engineState == SubtitleEngineState.stopped &&
            settings.activationMode == ActivationMode.autoSupportedApps &&
            settings.audioSourceMode == AudioSourceMode.microphone &&
            (settings.aiMode == AiProcessingMode.onDevice ||
                settings.cloudAudioConsentAccepted)) {
          await startSession();
        }
      case ForegroundAppChangedEvent(:final packageName, :final appLabel):
        if (settings.activationMode == ActivationMode.autoSupportedApps &&
            _state.isRunning) {
          _emit(
            _state.copyWith(
              pendingAppSwitchPackage: packageName,
              pendingAppSwitchLabel: appLabel,
            ),
          );
          if ((_state.capabilities?.supportsOverlay ?? false) &&
              (_state.permissions?.overlayGranted ?? false)) {
            await platformBridge.showAppSwitchPromptOverlay(
              packageName: packageName,
              appLabel: appLabel,
              promptText: isFa
                  ? 'آیا می‌خواهید زیرنویس در برنامه جدید نیز فعال شود؟'
                  : 'Enable subtitles in the new app too?',
              acceptLabel: isFa ? 'بله، ادامه بده' : 'Yes, continue',
              declineLabel: isFa ? 'خیر' : 'No',
              turnOffAllLabel:
                  isFa ? 'خاموش‌کردن کامل زیرنویس' : 'Turn off subtitles completely',
            );
          }
        }
      case AppSwitchDecisionEvent(:final decision):
        await respondToAppSwitch(decision);
      case OverlayPositionSavedEvent(
          :final normalizedX,
          :final normalizedY,
          :final widthFraction,
        ):
        final updatedStyle = settings.subtitleStyle.copyWith(
          position: SubtitlePosition.custom,
          customNormalizedX: normalizedX,
          customNormalizedY: normalizedY,
          widthFraction: widthFraction,
        );
        await settingsWriter(settings.copyWith(subtitleStyle: updatedStyle));
      case OverlayQuickActionEvent(:final action):
        if (action == 'stop') {
          await stopSession();
        } else if (action == 'pauseToggle') {
          if (_state.engineState == SubtitleEngineState.paused) {
            await resumeSession();
          } else {
            await pauseSession();
          }
        }
      case NativeSpeechResultEvent(
          :final text,
          :final languageCode,
          :final confidence,
          :final isFinal,
        ):
        if (_state.isRunning &&
            _state.engineState != SubtitleEngineState.paused) {
          if (_handledByNativeServiceEngine) {
            final clean = text.trim();
            if (clean.isEmpty) return;
            final lines = clean.split('\n');
            final orig = lines.first.trim();
            final trans =
                lines.length > 1 ? lines.sublist(1).join(' ').trim() : orig;
            final lang = (languageCode == null || languageCode.isEmpty)
                ? settings.speechSourceLanguage
                : languageCode;
            final seq = ++_sequenceCounter;
            final cue = SubtitleCue(
              sequenceId: seq,
              originalText: orig,
              translatedText: trans,
              detectedLanguageCode: lang,
              languageConfidence: confidence,
              targetLanguageCode: settings.targetLanguageCode,
              isFinal: isFinal,
              isPaused: false,
              timestamp: DateTime.now(),
            );
            _highestDisplayedSeq = seq;
            final metrics = isFinal
                ? _state.usageMetrics.increment(audioSeconds: 0.8)
                : _state.usageMetrics;
            _emit(
              _state.copyWith(
                currentCue: cue,
                detectedLanguageCode: lang,
                languageConfidence: confidence,
                needsLanguageConfirmation: false,
                usageMetrics: metrics,
              ),
            );
            if (isFinal) {
              await settingsStorage.saveCumulativeUsage(metrics);
              if (settings.transcriptSavingEnabled) {
                await _persistTranscriptIfEnabled(cue, settings);
              }
            }
            return;
          }

          final configs = await providerConfigs.loadAll();
          final policy = policyCoordinator.evaluate(
            settings: settings,
            thermalLevel: _state.thermalLevel,
            systemLowPower: false,
            availableMemoryMb: 1024,
          );
          await _handleRecognizedText(
            rawText: text,
            asrLanguageCode: languageCode,
            asrConfidence: confidence,
            isFinal: isFinal,
            sequenceId: ++_sequenceCounter,
            settings: settings,
            policy: policy,
            configs: configs,
          );
        }
      case NativeErrorEvent(:final errorCode, :final message):
        final category = switch (errorCode) {
          'drm_blocked' || 'no_audio' => MatnbebinErrorCategory.noAudio,
          'volume_muted' => MatnbebinErrorCategory.volumeMuted,
          'permission_denied' => MatnbebinErrorCategory.permissionDenied,
          'overlay_restricted' => MatnbebinErrorCategory.overlayRestricted,
          'service_stopped' => MatnbebinErrorCategory.backgroundStopped,
          _ => MatnbebinErrorCategory.osUnsupported,
        };
        _pushError(
          errorRecovery.buildRecord(
            category: category,
            technicalDetail: message,
            isPersian: isFa,
          ),
        );
        if (errorCode == 'volume_muted' && _state.currentCue == null) {
          await _pushSubtitleToNativeDisplays(
            SubtitleCue(
              sequenceId: 0,
              originalText: '',
              translatedText: isFa
                  ? 'ولوم مدیای گوشی روی ۰ است؛ برای زیرنویس حداقل ۱ درجه باز کنید یا هدفون وصل کنید'
                  : 'Media volume is 0; raise volume 1 step above 0 for capture.',
              detectedLanguageCode: settings.speechSourceLanguage,
              languageConfidence: 1.0,
              targetLanguageCode: settings.targetLanguageCode,
              isFinal: false,
              isPaused: false,
              timestamp: DateTime.now(),
            ),
            statusBadge: 'warning',
          );
        }
      case ThermalStateChangedEvent(:final level):
        if (level == ThermalLevel.serious || level == ThermalLevel.critical) {
          _pushError(
            errorRecovery.buildRecord(
              category: MatnbebinErrorCategory.thermalThrottle,
              isPersian: isFa,
            ),
          );
        }
        _emit(_state.copyWith(thermalLevel: level));
      case CaptureStateChangedEvent(:final state):
        if (state == 'drmBlocked') {
          _pushError(
            errorRecovery.buildRecord(
              category: MatnbebinErrorCategory.noAudio,
              isPersian: isFa,
            ),
          );
        } else if (state == 'stopped_by_overlay') {
          await stopSession();
        } else if (state == 'stopped_unexpected' && _state.isRunning) {
          _pushError(
            errorRecovery.buildRecord(
              category: MatnbebinErrorCategory.backgroundStopped,
              isPersian: isFa,
            ),
          );
          await stopSession();
        }
    }
  }

  void _pushError(AppErrorRecord record) {
    final latest = _state.errors.firstOrNull;
    if (latest != null &&
        latest.category == record.category &&
        record.occurredAt.difference(latest.occurredAt).inSeconds < 15) {
      return;
    }
    final next = [record, ..._state.errors].take(25).toList();
    _emit(_state.copyWith(errors: next));
  }

  bool _isPersianUi(AppSettings settings) {
    if (settings.uiLanguage == AppLanguage.fa) return true;
    if (settings.uiLanguage == AppLanguage.en) return false;
    return ui.PlatformDispatcher.instance.locale.languageCode.toLowerCase() == 'fa';
  }

  Future<void> dispose() async {
    await _pcmSub?.cancel();
    await _nativeSub?.cancel();
    await _resourceSub?.cancel();
    await _liveSession?.close();
    _liveSession = null;
  }
}
