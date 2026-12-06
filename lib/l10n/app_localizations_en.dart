// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Matnbebin';

  @override
  String get appTagline => 'Live Intelligent Subtitles & Translation';

  @override
  String get navHome => 'Home';

  @override
  String get navStatus => 'Status';

  @override
  String get navHistory => 'History';

  @override
  String get navSettings => 'Settings';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionSkip => 'Skip';

  @override
  String get actionBack => 'Back';

  @override
  String get actionDone => 'Done';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionStop => 'Stop';

  @override
  String get actionResetDefaults => 'Reset to Defaults';

  @override
  String get actionEnable => 'Enable';

  @override
  String get actionGrantPermission => 'Grant Permission';

  @override
  String get actionOpenSettings => 'Open Settings';

  @override
  String get actionTestConnection => 'Test Connection';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionClearAll => 'Clear All';

  @override
  String get actionCopy => 'Copy';

  @override
  String get actionSetMinVolume => 'Set Minimum Volume (1)';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusProcessing => 'Processing';

  @override
  String get statusListening => 'Listening';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusWarning => 'Warning';

  @override
  String get statusError => 'Error';

  @override
  String get statusStopped => 'Stopped';

  @override
  String get statusConnected => 'Connected';

  @override
  String get statusDisconnected => 'Disconnected';

  @override
  String get statusOffline => 'Offline';

  @override
  String get homeStartSubtitles => 'Start Subtitles';

  @override
  String get homeStopSubtitles => 'Stop Subtitles';

  @override
  String get homePauseSubtitles => 'Pause';

  @override
  String get homeResumeSubtitles => 'Resume';

  @override
  String get homeTargetLanguage => 'Target Language';

  @override
  String get homeAiMode => 'AI Mode';

  @override
  String get homeAppearanceShortcut => 'Subtitle Appearance';

  @override
  String get homePermissionsSummary => 'Permissions';

  @override
  String get homeConnectionSummary => 'Connection';

  @override
  String get homeAdvancedSettings => 'Advanced Settings';

  @override
  String get homeLivePreviewLabel => 'Live Subtitle Feed';

  @override
  String get homeNoActiveSubtitles =>
      'Tap Start Subtitles to begin real-time speech capture and translation.';

  @override
  String homeDetectedLangLabel(String lang) {
    return 'Detected: $lang';
  }

  @override
  String get homePermissionsOk => 'Required ready';

  @override
  String get homePermissionsAttention => 'Action needed';

  @override
  String get homeAutoStartBanner => 'Auto-sync with video playback is active';

  @override
  String get homeIosStartBroadcastBtn => 'Start iOS Screen Broadcast';

  @override
  String get homeIosStartPipBtn => 'Open Picture-in-Picture Subtitles';

  @override
  String get homeIosInAppMicBtn => 'Start In-App Mic Captions';

  @override
  String get aiModeCloud => 'Cloud AI';

  @override
  String get aiModeOnDevice => 'On-Device AI';

  @override
  String get qualityFast => 'Ultra Fast Live';

  @override
  String get qualityBalanced => 'Balanced';

  @override
  String get qualityAccurate => 'Ultra Accurate';

  @override
  String get styleSmartNatural => 'Smart Natural Translation';

  @override
  String get styleNatural => 'Natural';

  @override
  String get styleFormal => 'Formal';

  @override
  String get styleFaithful => 'Faithful';

  @override
  String get styleSpecialist => 'Specialist';

  @override
  String get outputOriginal => 'Original';

  @override
  String get outputTranslated => 'Translated';

  @override
  String get outputBilingual => 'Bilingual';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeAuto => 'Auto (System)';

  @override
  String get activationAuto => 'Auto-start when video plays';

  @override
  String get activationManual => 'Manual start';

  @override
  String get activationOff => 'Completely disabled';

  @override
  String get posTop => 'Top';

  @override
  String get posMiddle => 'Middle';

  @override
  String get posBottom => 'Bottom';

  @override
  String get posCustom => 'Custom Position';

  @override
  String get langAutoDetect => 'Auto Detect';

  @override
  String get langEnglish => 'English';

  @override
  String get langPersian => 'Persian';

  @override
  String get langArabic => 'Arabic';

  @override
  String get langTurkish => 'Turkish';

  @override
  String get langFrench => 'French';

  @override
  String get langGerman => 'German';

  @override
  String get langSpanish => 'Spanish';

  @override
  String get langRussian => 'Russian';

  @override
  String get langJapanese => 'Japanese';

  @override
  String get langKorean => 'Korean';

  @override
  String get langChinese => 'Chinese';

  @override
  String get langConfirmTitle => 'Confirm Spoken Language';

  @override
  String langConfirmBody(int confidence) {
    return 'Language detection has low confidence ($confidence%). Select the spoken language for clearer captions.';
  }

  @override
  String get appSwitchTitle => 'App Changed';

  @override
  String get appSwitchPrompt =>
      'Do you want to enable subtitles in the new app as well?';

  @override
  String get appSwitchYesContinue => 'Yes, continue';

  @override
  String get appSwitchNo => 'No';

  @override
  String get appSwitchTurnOffAll => 'Turn off subtitles completely';

  @override
  String onboardingStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingWelcomeTitle => 'Welcome to Matnbebin';

  @override
  String get onboardingWelcomeDesc =>
      'Live speech recognition and natural contextual translation designed for readability, battery efficiency, and privacy.';

  @override
  String get onboardingUiLangTitle => 'Choose Interface Language';

  @override
  String get onboardingUiLangDesc =>
      'Defaults to your system language when supported. You can change this anytime.';

  @override
  String get onboardingTargetLangTitle => 'Choose Target Subtitle Language';

  @override
  String get onboardingTargetLangDesc =>
      'Select the language you want videos and speech translated into.';

  @override
  String get onboardingAiModeTitle => 'Choose Processing Mode';

  @override
  String get onboardingAiModeDesc =>
      'Cloud AI delivers higher accuracy on any device (requires internet & consent). On-device AI reduces external data sharing when supported by your device.';

  @override
  String get onboardingGeminiTitle => 'Connect Gemini API Key';

  @override
  String get onboardingGeminiDesc =>
      'Get your free or paid Gemini API key from Google AI Studio and paste it below so Matnbebin can transcribe and translate live speech.';

  @override
  String get onboardingGeminiGetKeyBtn =>
      'Get Gemini API Key (Google AI Studio)';

  @override
  String get onboardingGeminiCopyLinkBtn => 'Copy Link';

  @override
  String get onboardingGeminiUrlCopied => 'Google AI Studio link copied.';

  @override
  String get onboardingGeminiSaveAndTest => 'Save & Verify Key';

  @override
  String get onboardingGeminiOnDeviceNote =>
      'You selected On-Device AI. You can skip this step or save a Gemini key as cloud backup.';

  @override
  String get onboardingPermissionsIntroTitle => 'Essential Permissions';

  @override
  String get onboardingPermissionsIntroDesc =>
      'Matnbebin only requests permissions required for live audio capture and subtitle display, explaining each before asking.';

  @override
  String get onboardingPermissionsRequestTitle => 'Enable Platform Permissions';

  @override
  String get onboardingPermissionsRequestDesc =>
      'If you decline a permission, Matnbebin will stay stable and explain available alternatives.';

  @override
  String get onboardingCompatibilityTitle => 'Device Compatibility Check';

  @override
  String get onboardingCompatibilityDesc =>
      'Here is what your operating system and hardware genuinely support right now.';

  @override
  String get onboardingGuideTitle => 'How to Start Live Subtitles';

  @override
  String get onboardingGuideDescAndroid =>
      'Tap Start Subtitles, approve internal audio capture when prompted, and drag the floating subtitle box to your preferred spot.';

  @override
  String get onboardingGuideDescIos =>
      'iOS restricts overlays over other apps. Use the system Screen Broadcast picker with Picture-in-Picture or In-App Live Captions.';

  @override
  String get screenAppearanceTitle => 'Subtitle Appearance';

  @override
  String get appearanceFontSize => 'Font Size';

  @override
  String get appearanceWidth => 'Subtitle Width';

  @override
  String get appearanceTextColor => 'Primary Text Color';

  @override
  String get appearanceOriginalColor => 'Original Text Color (Bilingual)';

  @override
  String get appearanceTranslatedColor => 'Translated Text Color';

  @override
  String get appearanceBgColor => 'Background Color';

  @override
  String get appearanceBgOpacity => 'Background Opacity';

  @override
  String get appearanceLines => 'Line Count';

  @override
  String get appearanceTwoLines => '2 Lines';

  @override
  String get appearanceThreeLines => '3 Lines';

  @override
  String get appearancePosition => 'Display Position';

  @override
  String get appearanceSafeMargin => 'Safe Margin';

  @override
  String get appearanceLockPosition => 'Lock Subtitle Position';

  @override
  String get appearanceLivePreview => 'Live Preview';

  @override
  String get appearancePreviewOriginal =>
      'Let us check how this looks over a live video.';

  @override
  String get appearancePreviewTranslated =>
      'بیایید ببینیم این زیرنویس روی ویدیو چطور دیده می‌شود.';

  @override
  String get appearanceIosNote =>
      'On iOS, appearance applies to In-App Captions and Picture-in-Picture rendering; system-wide overlays over other apps are not permitted by iOS.';

  @override
  String get screenLanguagesTitle => 'Language Settings';

  @override
  String get languagesUiLabel => 'Interface Language';

  @override
  String get languagesSourceLabel => 'Speech Language';

  @override
  String get languagesTargetLabel => 'Target Language';

  @override
  String get languagesOutputModeLabel => 'Subtitle Output Mode';

  @override
  String get languagesMoreSoon =>
      'Additional languages can be added cleanly via the modular language registry.';

  @override
  String get screenAiSettingsTitle => 'AI Settings';

  @override
  String get aiProcessingMode => 'Processing Mode';

  @override
  String get aiQualityTier => 'Quality Level';

  @override
  String get aiTranslationStyle => 'Translation Style';

  @override
  String get aiProfanityFilter => 'Censor Profanity';

  @override
  String get aiProfanityFilterDesc =>
      'Off by default so speaker intent stays faithful unless enabled.';

  @override
  String get aiOnDeviceUnsupportedNotice =>
      'Your device or OS configuration has limited on-device speech support. You can switch to Cloud AI or use ML Kit offline text translation.';

  @override
  String get aiSwitchToCloud => 'Switch to Cloud AI';

  @override
  String get aiDownloadMlKitModels => 'Prepare Offline Translation Packs';

  @override
  String get screenProvidersTitle => 'AI Provider Management';

  @override
  String get providersActiveSpeech => 'Speech Provider';

  @override
  String get providersActiveTranslation => 'Translation Provider';

  @override
  String get providersApiKeyLabel => 'API Key';

  @override
  String get providersApiKeyStored => 'Key stored securely in OS vault';

  @override
  String get providersApiKeyHint =>
      'Paste your API key (never logged or synced)';

  @override
  String get providersRemoveKey => 'Remove Key';

  @override
  String get providersModelLabel => 'Model';

  @override
  String get providersEndpointLabel => 'Endpoint URL';

  @override
  String providersTestSuccess(int latencyMs) {
    return 'Connection verified ($latencyMs ms)';
  }

  @override
  String providersTestFailed(String reason) {
    return 'Connection failed: $reason';
  }

  @override
  String get providersManagedGatewayTitle =>
      'Matnbebin Managed Gateway (Future)';

  @override
  String get providersManagedGatewayDesc =>
      'Ready for Phase 2 server-hosted keys and subscription plans without app core changes.';

  @override
  String get screenCompatibilityTitle => 'Permissions & Compatibility';

  @override
  String get compatAndroidPlayback => 'Internal Audio Capture (Android 10+)';

  @override
  String get compatAndroidPlaybackDesc =>
      'Apps with DRM or allowAudioPlaybackCapture=false block internal audio, and Android zeroes playback capture if media volume is 0 (keep at least 1 volume step); Microphone mode remains available.';

  @override
  String get compatOverlay => 'Floating Subtitle Overlay';

  @override
  String get compatAppSwitch =>
      'App-Switch Detection (Optional • Usage Access)';

  @override
  String get compatMediaSession =>
      'Pause/Play Detection (Optional • Notification Access)';

  @override
  String get compatIosLimitationTitle => 'iOS System Limitations';

  @override
  String get compatIosLimitationBody =>
      'Apple iOS does not allow apps to draw overlays above third-party apps or silently record other apps. Use ReplayKit Screen Broadcast + Picture-in-Picture, Live Activities, or In-App Live Mode.';

  @override
  String get compatMic => 'Audio Capture Access (Internal Audio & Mic)';

  @override
  String get compatSpeech => 'On-Device Speech Recognition';

  @override
  String get compatNotifications => 'Service Notifications';

  @override
  String get screenStatusTitle => 'Processing Status';

  @override
  String get statusSubtitlesState => 'Subtitle Engine';

  @override
  String get statusProcessingState => 'Pipeline State';

  @override
  String get statusDetectedLanguage => 'Detected Language';

  @override
  String get statusTargetLanguage => 'Target Language';

  @override
  String get statusActiveProvider => 'Active Provider';

  @override
  String get statusNetworkState => 'Internet Connection';

  @override
  String get statusPermissionsState => 'Permissions';

  @override
  String get statusQualityState => 'Quality Level';

  @override
  String get statusApiUsage => 'API Usage (Session / Total)';

  @override
  String get statusCreditsRemaining => 'Remaining Credit / Plan';

  @override
  String get statusCreditsByok => 'Personal API Key (Direct Billing)';

  @override
  String get statusCreditsOnDevice => 'On-Device (No Cloud Billing)';

  @override
  String statusUsageSummary(int requests, String minutes) {
    return '$requests requests • $minutes min audio';
  }

  @override
  String get screenPrivacyTitle => 'Privacy Settings';

  @override
  String get privacyCloudConsentTitle => 'Cloud Audio Processing Consent';

  @override
  String privacyCloudConsentDesc(String provider) {
    return 'Before sending audio chunks to $provider, Matnbebin informs you clearly. Audio is processed transiently in memory and never saved to disk.';
  }

  @override
  String get privacyDisableCloud => 'Disable Cloud AI';

  @override
  String get privacyTranscriptSaving => 'Save Transcript History';

  @override
  String get privacyTranscriptOffByDefault =>
      'Disabled by default for privacy.';

  @override
  String get privacySaveMode => 'What to Save';

  @override
  String get privacySaveOriginal => 'Original Only';

  @override
  String get privacySaveTranslated => 'Translated Only';

  @override
  String get privacySaveBoth => 'Both Original & Translated';

  @override
  String get privacyClearTemp => 'Clear Temporary Data';

  @override
  String get privacyClearHistory => 'Delete Saved History';

  @override
  String get privacyPolicySummaryTitle => 'Privacy Policy Summary';

  @override
  String get privacyPolicySummaryBody =>
      'Matnbebin minimizes data collection: API keys reside solely in Android Keystore / iOS Keychain, logs redact credentials, transcripts stay disabled unless enabled, and Cloud audio leaves the device only with your consent.';

  @override
  String get screenHistoryTitle => 'Transcript History';

  @override
  String get historyEmpty =>
      'No saved transcripts. Enable history saving in Privacy Settings if you want to keep captions.';

  @override
  String get historySearchHint => 'Search saved transcripts...';

  @override
  String get screenHelpTitle => 'Help & Support';

  @override
  String get helpActivateTitle => 'How to Activate Live Subtitles';

  @override
  String get helpPermissionsTitle => 'Understanding Permissions';

  @override
  String get helpCloudVsDeviceTitle => 'Cloud AI vs. On-Device AI';

  @override
  String get helpAndroidLimitsTitle => 'Android Capabilities & Limits';

  @override
  String get helpIosLimitsTitle => 'iOS Capabilities & Limits';

  @override
  String get helpDataUsageTitle => 'Mobile Data & Battery Guide';

  @override
  String get helpAppearanceTitle => 'Customizing Subtitle Appearance';

  @override
  String get helpFaqTitle => 'Frequently Asked Questions';

  @override
  String get helpTroubleshootTitle => 'Troubleshooting';

  @override
  String get screenSettingsTitle => 'General Settings';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsActivationMode => 'Activation Mode';

  @override
  String get settingsBatterySaver => 'Battery Saver';

  @override
  String get settingsBatterySaverDesc =>
      'Limits background processing and reduces Cloud request cadence.';

  @override
  String get settingsCellularWarning => 'Mobile Data Warning';

  @override
  String get settingsCellularWarningDesc =>
      'Notify and allow pausing when switching from Wi-Fi to cellular.';

  @override
  String get settingsNonEssentialNotifs => 'Non-Essential Notifications';

  @override
  String get settingsNonEssentialNotifsDesc =>
      'Optional status tips. Critical service and error alerts remain active.';

  @override
  String get settingsLinksSection => 'Configuration & Tools';

  @override
  String get screenAboutTitle => 'About Matnbebin';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutDescription =>
      'Matnbebin is built with Clean Architecture, provider-agnostic AI adapters, and strict Privacy by Design for real-world live subtitle generation.';

  @override
  String get screenErrorsTitle => 'Error & Recovery';

  @override
  String get errorsEmpty => 'No recent errors. All systems operating normally.';

  @override
  String get errorNoAudioTitle => 'No Audio Detected';

  @override
  String get errorNoAudioMsg =>
      'This app may block internal playback capture or playback is muted. Switch to Microphone mode or play media.';

  @override
  String get errorPermissionDeniedTitle => 'Permission Required';

  @override
  String get errorPermissionDeniedMsg =>
      'A required permission was declined. Grant it in Settings or switch to a supported mode.';

  @override
  String get errorOfflineTitle => 'No Internet Connection';

  @override
  String get errorOfflineMsg =>
      'Cloud AI needs an active connection. Reconnect or switch to On-Device AI.';

  @override
  String get errorApiTitle => 'AI Service Error';

  @override
  String get errorApiMsg =>
      'Check your API key, model name, or quota in AI Provider Management.';

  @override
  String get errorThermalTitle => 'Device Warming Up';

  @override
  String get errorThermalMsg =>
      'Processing pace was automatically reduced to protect device temperature and battery.';

  @override
  String get errorCellularSwitchTitle => 'Switched to Mobile Data';

  @override
  String get errorCellularSwitchMsg =>
      'Live Cloud subtitles consume mobile data. Continue or pause processing.';

  @override
  String get consentModalTitle => 'Allow Cloud Audio Processing?';

  @override
  String consentModalBody(String provider) {
    return 'To transcribe and translate speech in Cloud mode, active speech segments are sent securely over HTTPS to $provider. Silence is filtered locally and audio is not stored on device.';
  }

  @override
  String get consentAccept => 'I Understand & Allow';

  @override
  String get consentUseOnDevice => 'Use On-Device Instead';
}
