import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/provider_models.dart';
import '../../domain/repositories/repositories.dart';

/// Persistent local store for non-secret settings, provider configs, and recovery flags.
class SettingsStorage
    implements SettingsRepository, ProviderConfigRepository {
  SettingsStorage([this._prefs]);

  SharedPreferences? _prefs;

  static const _settingsKey = 'matnbebin_app_settings_v2';
  static const _legacySettingsKeyV1 = 'matnbebin_app_settings_v1';
  static const _providersKey = 'matnbebin_provider_configs_v1';
  static const _totalReqKey = 'matnbebin_usage_total_requests';
  static const _totalAudioSecKey = 'matnbebin_usage_total_audio_seconds';
  static const _activeSessionFlagKey = 'matnbebin_session_active_flag';

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<AppSettings> loadSettings() async {
    final prefs = await _instance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      // Carry forward user consent/onboarding on APK upgrade while adopting v2 defaults.
      final legacyRaw = prefs.getString(_legacySettingsKeyV1);
      var migrated = AppSettings.defaults();
      if (legacyRaw != null && legacyRaw.isNotEmpty) {
        try {
          final legacyMap = jsonDecode(legacyRaw) as Map<String, dynamic>;
          final legacy = AppSettings.fromJson(legacyMap);
          migrated = migrated.copyWith(
            onboardingCompleted: legacy.onboardingCompleted,
            cloudAudioConsentAccepted: legacy.cloudAudioConsentAccepted,
            uiLanguage: legacy.uiLanguage,
            themePreference: legacy.themePreference,
          );
          await saveSettings(migrated);
        } catch (_) {}
      }
      return migrated;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return AppSettings.defaults();
    }
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _instance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  @override
  Future<AppSettings> resetDefaults() async {
    final defaults = AppSettings.defaults().copyWith(onboardingCompleted: true);
    await saveSettings(defaults);
    return defaults;
  }

  @override
  Future<Map<ProviderType, ProviderConfig>> loadAll() async {
    final defaults = ProviderConfig.defaultCatalog();
    final prefs = await _instance();
    final raw = prefs.getString(_providersKey);
    if (raw == null || raw.isEmpty) {
      return defaults;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          var parsed = ProviderConfig.fromJson(
            entry.value as Map<String, dynamic>,
          );
          if (parsed.type == ProviderType.gemini &&
              (parsed.speechModel.trim().isEmpty ||
                  parsed.speechModel == 'gemini-3.5-flash-lite' ||
                  parsed.speechModel == 'gemini-3.5-transcribe')) {
            parsed = parsed.copyWith(speechModel: 'gemini-3.5-transcribe-live');
          }
          defaults[parsed.type] = parsed;
        }
      }
      return defaults;
    } catch (_) {
      return defaults;
    }
  }

  @override
  Future<void> save(ProviderConfig config) async {
    final all = await loadAll();
    all[config.type] = config;
    final serialized = <String, dynamic>{
      for (final entry in all.entries) entry.key.name: entry.value.toJson(),
    };
    final prefs = await _instance();
    await prefs.setString(_providersKey, jsonEncode(serialized));
  }

  @override
  Future<void> resetAll() async {
    final prefs = await _instance();
    await prefs.remove(_providersKey);
  }

  /// Reads cumulative API usage counters.
  Future<UsageMetrics> loadCumulativeUsage() async {
    final prefs = await _instance();
    return UsageMetrics(
      sessionRequests: 0,
      totalRequests: prefs.getInt(_totalReqKey) ?? 0,
      sessionAudioSeconds: 0,
      totalAudioSeconds: prefs.getDouble(_totalAudioSecKey) ?? 0.0,
      lastUpdated: DateTime.now(),
    );
  }

  /// Persists cumulative API usage counters.
  Future<void> saveCumulativeUsage(UsageMetrics metrics) async {
    final prefs = await _instance();
    await prefs.setInt(_totalReqKey, metrics.totalRequests);
    await prefs.setDouble(_totalAudioSecKey, metrics.totalAudioSeconds);
  }

  /// Marks whether a live subtitle session is currently running for crash recovery.
  Future<void> setActiveSessionCrashSentinel(bool active) async {
    final prefs = await _instance();
    await prefs.setBool(_activeSessionFlagKey, active);
  }

  /// Returns true if the previous session exited without clean stop.
  Future<bool> consumeActiveSessionCrashSentinel() async {
    final prefs = await _instance();
    final wasActive = prefs.getBool(_activeSessionFlagKey) ?? false;
    if (wasActive) {
      await prefs.setBool(_activeSessionFlagKey, false);
    }
    return wasActive;
  }
}
