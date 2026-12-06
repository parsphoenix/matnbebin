import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Matnbebin'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Live Intelligent Subtitles & Translation'**
  String get appTagline;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get navStatus;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get actionSkip;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get actionStop;

  /// No description provided for @actionResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get actionResetDefaults;

  /// No description provided for @actionEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get actionEnable;

  /// No description provided for @actionGrantPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Permission'**
  String get actionGrantPermission;

  /// No description provided for @actionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get actionOpenSettings;

  /// No description provided for @actionTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get actionTestConnection;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get actionClearAll;

  /// No description provided for @actionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get actionCopy;

  /// No description provided for @actionSetMinVolume.
  ///
  /// In en, this message translates to:
  /// **'Set Minimum Volume (1)'**
  String get actionSetMinVolume;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// No description provided for @statusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get statusProcessing;

  /// No description provided for @statusListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get statusListening;

  /// No description provided for @statusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get statusWarning;

  /// No description provided for @statusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get statusError;

  /// No description provided for @statusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get statusStopped;

  /// No description provided for @statusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get statusConnected;

  /// No description provided for @statusDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get statusDisconnected;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get statusOffline;

  /// No description provided for @homeStartSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Start Subtitles'**
  String get homeStartSubtitles;

  /// No description provided for @homeStopSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Stop Subtitles'**
  String get homeStopSubtitles;

  /// No description provided for @homePauseSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get homePauseSubtitles;

  /// No description provided for @homeResumeSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get homeResumeSubtitles;

  /// No description provided for @homeTargetLanguage.
  ///
  /// In en, this message translates to:
  /// **'Target Language'**
  String get homeTargetLanguage;

  /// No description provided for @homeAiMode.
  ///
  /// In en, this message translates to:
  /// **'AI Mode'**
  String get homeAiMode;

  /// No description provided for @homeAppearanceShortcut.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Appearance'**
  String get homeAppearanceShortcut;

  /// No description provided for @homePermissionsSummary.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get homePermissionsSummary;

  /// No description provided for @homeConnectionSummary.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get homeConnectionSummary;

  /// No description provided for @homeAdvancedSettings.
  ///
  /// In en, this message translates to:
  /// **'Advanced Settings'**
  String get homeAdvancedSettings;

  /// No description provided for @homeLivePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Live Subtitle Feed'**
  String get homeLivePreviewLabel;

  /// No description provided for @homeNoActiveSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Tap Start Subtitles to begin real-time speech capture and translation.'**
  String get homeNoActiveSubtitles;

  /// No description provided for @homeDetectedLangLabel.
  ///
  /// In en, this message translates to:
  /// **'Detected: {lang}'**
  String homeDetectedLangLabel(String lang);

  /// No description provided for @homePermissionsOk.
  ///
  /// In en, this message translates to:
  /// **'Required ready'**
  String get homePermissionsOk;

  /// No description provided for @homePermissionsAttention.
  ///
  /// In en, this message translates to:
  /// **'Action needed'**
  String get homePermissionsAttention;

  /// No description provided for @homeAutoStartBanner.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync with video playback is active'**
  String get homeAutoStartBanner;

  /// No description provided for @homeIosStartBroadcastBtn.
  ///
  /// In en, this message translates to:
  /// **'Start iOS Screen Broadcast'**
  String get homeIosStartBroadcastBtn;

  /// No description provided for @homeIosStartPipBtn.
  ///
  /// In en, this message translates to:
  /// **'Open Picture-in-Picture Subtitles'**
  String get homeIosStartPipBtn;

  /// No description provided for @homeIosInAppMicBtn.
  ///
  /// In en, this message translates to:
  /// **'Start In-App Mic Captions'**
  String get homeIosInAppMicBtn;

  /// No description provided for @aiModeCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI'**
  String get aiModeCloud;

  /// No description provided for @aiModeOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On-Device AI'**
  String get aiModeOnDevice;

  /// No description provided for @qualityFast.
  ///
  /// In en, this message translates to:
  /// **'Ultra Fast Live'**
  String get qualityFast;

  /// No description provided for @qualityBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get qualityBalanced;

  /// No description provided for @qualityAccurate.
  ///
  /// In en, this message translates to:
  /// **'Ultra Accurate'**
  String get qualityAccurate;

  /// No description provided for @styleSmartNatural.
  ///
  /// In en, this message translates to:
  /// **'Smart Natural Translation'**
  String get styleSmartNatural;

  /// No description provided for @styleNatural.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get styleNatural;

  /// No description provided for @styleFormal.
  ///
  /// In en, this message translates to:
  /// **'Formal'**
  String get styleFormal;

  /// No description provided for @styleFaithful.
  ///
  /// In en, this message translates to:
  /// **'Faithful'**
  String get styleFaithful;

  /// No description provided for @styleSpecialist.
  ///
  /// In en, this message translates to:
  /// **'Specialist'**
  String get styleSpecialist;

  /// No description provided for @outputOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get outputOriginal;

  /// No description provided for @outputTranslated.
  ///
  /// In en, this message translates to:
  /// **'Translated'**
  String get outputTranslated;

  /// No description provided for @outputBilingual.
  ///
  /// In en, this message translates to:
  /// **'Bilingual'**
  String get outputBilingual;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto (System)'**
  String get themeAuto;

  /// No description provided for @activationAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto-start when video plays'**
  String get activationAuto;

  /// No description provided for @activationManual.
  ///
  /// In en, this message translates to:
  /// **'Manual start'**
  String get activationManual;

  /// No description provided for @activationOff.
  ///
  /// In en, this message translates to:
  /// **'Completely disabled'**
  String get activationOff;

  /// No description provided for @posTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get posTop;

  /// No description provided for @posMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle'**
  String get posMiddle;

  /// No description provided for @posBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get posBottom;

  /// No description provided for @posCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom Position'**
  String get posCustom;

  /// No description provided for @langAutoDetect.
  ///
  /// In en, this message translates to:
  /// **'Auto Detect'**
  String get langAutoDetect;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @langPersian.
  ///
  /// In en, this message translates to:
  /// **'Persian'**
  String get langPersian;

  /// No description provided for @langArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get langArabic;

  /// No description provided for @langTurkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get langTurkish;

  /// No description provided for @langFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get langFrench;

  /// No description provided for @langGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get langGerman;

  /// No description provided for @langSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get langSpanish;

  /// No description provided for @langRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get langRussian;

  /// No description provided for @langJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get langJapanese;

  /// No description provided for @langKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get langKorean;

  /// No description provided for @langChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get langChinese;

  /// No description provided for @langConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Spoken Language'**
  String get langConfirmTitle;

  /// No description provided for @langConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Language detection has low confidence ({confidence}%). Select the spoken language for clearer captions.'**
  String langConfirmBody(int confidence);

  /// No description provided for @appSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'App Changed'**
  String get appSwitchTitle;

  /// No description provided for @appSwitchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Do you want to enable subtitles in the new app as well?'**
  String get appSwitchPrompt;

  /// No description provided for @appSwitchYesContinue.
  ///
  /// In en, this message translates to:
  /// **'Yes, continue'**
  String get appSwitchYesContinue;

  /// No description provided for @appSwitchNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get appSwitchNo;

  /// No description provided for @appSwitchTurnOffAll.
  ///
  /// In en, this message translates to:
  /// **'Turn off subtitles completely'**
  String get appSwitchTurnOffAll;

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepOf(int current, int total);

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Matnbebin'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeDesc.
  ///
  /// In en, this message translates to:
  /// **'Live speech recognition and natural contextual translation designed for readability, battery efficiency, and privacy.'**
  String get onboardingWelcomeDesc;

  /// No description provided for @onboardingUiLangTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Interface Language'**
  String get onboardingUiLangTitle;

  /// No description provided for @onboardingUiLangDesc.
  ///
  /// In en, this message translates to:
  /// **'Defaults to your system language when supported. You can change this anytime.'**
  String get onboardingUiLangDesc;

  /// No description provided for @onboardingTargetLangTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Target Subtitle Language'**
  String get onboardingTargetLangTitle;

  /// No description provided for @onboardingTargetLangDesc.
  ///
  /// In en, this message translates to:
  /// **'Select the language you want videos and speech translated into.'**
  String get onboardingTargetLangDesc;

  /// No description provided for @onboardingAiModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Processing Mode'**
  String get onboardingAiModeTitle;

  /// No description provided for @onboardingAiModeDesc.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI delivers higher accuracy on any device (requires internet & consent). On-device AI reduces external data sharing when supported by your device.'**
  String get onboardingAiModeDesc;

  /// No description provided for @onboardingGeminiTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect Gemini API Key'**
  String get onboardingGeminiTitle;

  /// No description provided for @onboardingGeminiDesc.
  ///
  /// In en, this message translates to:
  /// **'Get your free or paid Gemini API key from Google AI Studio and paste it below so Matnbebin can transcribe and translate live speech.'**
  String get onboardingGeminiDesc;

  /// No description provided for @onboardingGeminiGetKeyBtn.
  ///
  /// In en, this message translates to:
  /// **'Get Gemini API Key (Google AI Studio)'**
  String get onboardingGeminiGetKeyBtn;

  /// No description provided for @onboardingGeminiCopyLinkBtn.
  ///
  /// In en, this message translates to:
  /// **'Copy Link'**
  String get onboardingGeminiCopyLinkBtn;

  /// No description provided for @onboardingGeminiUrlCopied.
  ///
  /// In en, this message translates to:
  /// **'Google AI Studio link copied.'**
  String get onboardingGeminiUrlCopied;

  /// No description provided for @onboardingGeminiSaveAndTest.
  ///
  /// In en, this message translates to:
  /// **'Save & Verify Key'**
  String get onboardingGeminiSaveAndTest;

  /// No description provided for @onboardingGeminiOnDeviceNote.
  ///
  /// In en, this message translates to:
  /// **'You selected On-Device AI. You can skip this step or save a Gemini key as cloud backup.'**
  String get onboardingGeminiOnDeviceNote;

  /// No description provided for @onboardingPermissionsIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Essential Permissions'**
  String get onboardingPermissionsIntroTitle;

  /// No description provided for @onboardingPermissionsIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'Matnbebin only requests permissions required for live audio capture and subtitle display, explaining each before asking.'**
  String get onboardingPermissionsIntroDesc;

  /// No description provided for @onboardingPermissionsRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Platform Permissions'**
  String get onboardingPermissionsRequestTitle;

  /// No description provided for @onboardingPermissionsRequestDesc.
  ///
  /// In en, this message translates to:
  /// **'If you decline a permission, Matnbebin will stay stable and explain available alternatives.'**
  String get onboardingPermissionsRequestDesc;

  /// No description provided for @onboardingCompatibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Device Compatibility Check'**
  String get onboardingCompatibilityTitle;

  /// No description provided for @onboardingCompatibilityDesc.
  ///
  /// In en, this message translates to:
  /// **'Here is what your operating system and hardware genuinely support right now.'**
  String get onboardingCompatibilityDesc;

  /// No description provided for @onboardingGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to Start Live Subtitles'**
  String get onboardingGuideTitle;

  /// No description provided for @onboardingGuideDescAndroid.
  ///
  /// In en, this message translates to:
  /// **'Tap Start Subtitles, approve internal audio capture when prompted, and drag the floating subtitle box to your preferred spot.'**
  String get onboardingGuideDescAndroid;

  /// No description provided for @onboardingGuideDescIos.
  ///
  /// In en, this message translates to:
  /// **'iOS restricts overlays over other apps. Use the system Screen Broadcast picker with Picture-in-Picture or In-App Live Captions.'**
  String get onboardingGuideDescIos;

  /// No description provided for @screenAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Appearance'**
  String get screenAppearanceTitle;

  /// No description provided for @appearanceFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get appearanceFontSize;

  /// No description provided for @appearanceWidth.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Width'**
  String get appearanceWidth;

  /// No description provided for @appearanceTextColor.
  ///
  /// In en, this message translates to:
  /// **'Primary Text Color'**
  String get appearanceTextColor;

  /// No description provided for @appearanceOriginalColor.
  ///
  /// In en, this message translates to:
  /// **'Original Text Color (Bilingual)'**
  String get appearanceOriginalColor;

  /// No description provided for @appearanceTranslatedColor.
  ///
  /// In en, this message translates to:
  /// **'Translated Text Color'**
  String get appearanceTranslatedColor;

  /// No description provided for @appearanceBgColor.
  ///
  /// In en, this message translates to:
  /// **'Background Color'**
  String get appearanceBgColor;

  /// No description provided for @appearanceBgOpacity.
  ///
  /// In en, this message translates to:
  /// **'Background Opacity'**
  String get appearanceBgOpacity;

  /// No description provided for @appearanceLines.
  ///
  /// In en, this message translates to:
  /// **'Line Count'**
  String get appearanceLines;

  /// No description provided for @appearanceTwoLines.
  ///
  /// In en, this message translates to:
  /// **'2 Lines'**
  String get appearanceTwoLines;

  /// No description provided for @appearanceThreeLines.
  ///
  /// In en, this message translates to:
  /// **'3 Lines'**
  String get appearanceThreeLines;

  /// No description provided for @appearancePosition.
  ///
  /// In en, this message translates to:
  /// **'Display Position'**
  String get appearancePosition;

  /// No description provided for @appearanceSafeMargin.
  ///
  /// In en, this message translates to:
  /// **'Safe Margin'**
  String get appearanceSafeMargin;

  /// No description provided for @appearanceLockPosition.
  ///
  /// In en, this message translates to:
  /// **'Lock Subtitle Position'**
  String get appearanceLockPosition;

  /// No description provided for @appearanceLivePreview.
  ///
  /// In en, this message translates to:
  /// **'Live Preview'**
  String get appearanceLivePreview;

  /// No description provided for @appearancePreviewOriginal.
  ///
  /// In en, this message translates to:
  /// **'Let us check how this looks over a live video.'**
  String get appearancePreviewOriginal;

  /// No description provided for @appearancePreviewTranslated.
  ///
  /// In en, this message translates to:
  /// **'بیایید ببینیم این زیرنویس روی ویدیو چطور دیده می‌شود.'**
  String get appearancePreviewTranslated;

  /// No description provided for @appearanceIosNote.
  ///
  /// In en, this message translates to:
  /// **'On iOS, appearance applies to In-App Captions and Picture-in-Picture rendering; system-wide overlays over other apps are not permitted by iOS.'**
  String get appearanceIosNote;

  /// No description provided for @screenLanguagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Language Settings'**
  String get screenLanguagesTitle;

  /// No description provided for @languagesUiLabel.
  ///
  /// In en, this message translates to:
  /// **'Interface Language'**
  String get languagesUiLabel;

  /// No description provided for @languagesSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Speech Language'**
  String get languagesSourceLabel;

  /// No description provided for @languagesTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Language'**
  String get languagesTargetLabel;

  /// No description provided for @languagesOutputModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Output Mode'**
  String get languagesOutputModeLabel;

  /// No description provided for @languagesMoreSoon.
  ///
  /// In en, this message translates to:
  /// **'Additional languages can be added cleanly via the modular language registry.'**
  String get languagesMoreSoon;

  /// No description provided for @screenAiSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Settings'**
  String get screenAiSettingsTitle;

  /// No description provided for @aiProcessingMode.
  ///
  /// In en, this message translates to:
  /// **'Processing Mode'**
  String get aiProcessingMode;

  /// No description provided for @aiQualityTier.
  ///
  /// In en, this message translates to:
  /// **'Quality Level'**
  String get aiQualityTier;

  /// No description provided for @aiTranslationStyle.
  ///
  /// In en, this message translates to:
  /// **'Translation Style'**
  String get aiTranslationStyle;

  /// No description provided for @aiProfanityFilter.
  ///
  /// In en, this message translates to:
  /// **'Censor Profanity'**
  String get aiProfanityFilter;

  /// No description provided for @aiProfanityFilterDesc.
  ///
  /// In en, this message translates to:
  /// **'Off by default so speaker intent stays faithful unless enabled.'**
  String get aiProfanityFilterDesc;

  /// No description provided for @aiOnDeviceUnsupportedNotice.
  ///
  /// In en, this message translates to:
  /// **'Your device or OS configuration has limited on-device speech support. You can switch to Cloud AI or use ML Kit offline text translation.'**
  String get aiOnDeviceUnsupportedNotice;

  /// No description provided for @aiSwitchToCloud.
  ///
  /// In en, this message translates to:
  /// **'Switch to Cloud AI'**
  String get aiSwitchToCloud;

  /// No description provided for @aiDownloadMlKitModels.
  ///
  /// In en, this message translates to:
  /// **'Prepare Offline Translation Packs'**
  String get aiDownloadMlKitModels;

  /// No description provided for @screenProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Provider Management'**
  String get screenProvidersTitle;

  /// No description provided for @providersActiveSpeech.
  ///
  /// In en, this message translates to:
  /// **'Speech Provider'**
  String get providersActiveSpeech;

  /// No description provided for @providersActiveTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation Provider'**
  String get providersActiveTranslation;

  /// No description provided for @providersApiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get providersApiKeyLabel;

  /// No description provided for @providersApiKeyStored.
  ///
  /// In en, this message translates to:
  /// **'Key stored securely in OS vault'**
  String get providersApiKeyStored;

  /// No description provided for @providersApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your API key (never logged or synced)'**
  String get providersApiKeyHint;

  /// No description provided for @providersRemoveKey.
  ///
  /// In en, this message translates to:
  /// **'Remove Key'**
  String get providersRemoveKey;

  /// No description provided for @providersModelLabel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get providersModelLabel;

  /// No description provided for @providersEndpointLabel.
  ///
  /// In en, this message translates to:
  /// **'Endpoint URL'**
  String get providersEndpointLabel;

  /// No description provided for @providersTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connection verified ({latencyMs} ms)'**
  String providersTestSuccess(int latencyMs);

  /// No description provided for @providersTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed: {reason}'**
  String providersTestFailed(String reason);

  /// No description provided for @providersManagedGatewayTitle.
  ///
  /// In en, this message translates to:
  /// **'Matnbebin Managed Gateway (Future)'**
  String get providersManagedGatewayTitle;

  /// No description provided for @providersManagedGatewayDesc.
  ///
  /// In en, this message translates to:
  /// **'Ready for Phase 2 server-hosted keys and subscription plans without app core changes.'**
  String get providersManagedGatewayDesc;

  /// No description provided for @screenCompatibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions & Compatibility'**
  String get screenCompatibilityTitle;

  /// No description provided for @compatAndroidPlayback.
  ///
  /// In en, this message translates to:
  /// **'Internal Audio Capture (Android 10+)'**
  String get compatAndroidPlayback;

  /// No description provided for @compatAndroidPlaybackDesc.
  ///
  /// In en, this message translates to:
  /// **'Apps with DRM or allowAudioPlaybackCapture=false block internal audio, and Android zeroes playback capture if media volume is 0 (keep at least 1 volume step); Microphone mode remains available.'**
  String get compatAndroidPlaybackDesc;

  /// No description provided for @compatOverlay.
  ///
  /// In en, this message translates to:
  /// **'Floating Subtitle Overlay'**
  String get compatOverlay;

  /// No description provided for @compatAppSwitch.
  ///
  /// In en, this message translates to:
  /// **'App-Switch Detection (Optional • Usage Access)'**
  String get compatAppSwitch;

  /// No description provided for @compatMediaSession.
  ///
  /// In en, this message translates to:
  /// **'Pause/Play Detection (Optional • Notification Access)'**
  String get compatMediaSession;

  /// No description provided for @compatIosLimitationTitle.
  ///
  /// In en, this message translates to:
  /// **'iOS System Limitations'**
  String get compatIosLimitationTitle;

  /// No description provided for @compatIosLimitationBody.
  ///
  /// In en, this message translates to:
  /// **'Apple iOS does not allow apps to draw overlays above third-party apps or silently record other apps. Use ReplayKit Screen Broadcast + Picture-in-Picture, Live Activities, or In-App Live Mode.'**
  String get compatIosLimitationBody;

  /// No description provided for @compatMic.
  ///
  /// In en, this message translates to:
  /// **'Audio Capture Access (Internal Audio & Mic)'**
  String get compatMic;

  /// No description provided for @compatSpeech.
  ///
  /// In en, this message translates to:
  /// **'On-Device Speech Recognition'**
  String get compatSpeech;

  /// No description provided for @compatNotifications.
  ///
  /// In en, this message translates to:
  /// **'Service Notifications'**
  String get compatNotifications;

  /// No description provided for @screenStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Processing Status'**
  String get screenStatusTitle;

  /// No description provided for @statusSubtitlesState.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Engine'**
  String get statusSubtitlesState;

  /// No description provided for @statusProcessingState.
  ///
  /// In en, this message translates to:
  /// **'Pipeline State'**
  String get statusProcessingState;

  /// No description provided for @statusDetectedLanguage.
  ///
  /// In en, this message translates to:
  /// **'Detected Language'**
  String get statusDetectedLanguage;

  /// No description provided for @statusTargetLanguage.
  ///
  /// In en, this message translates to:
  /// **'Target Language'**
  String get statusTargetLanguage;

  /// No description provided for @statusActiveProvider.
  ///
  /// In en, this message translates to:
  /// **'Active Provider'**
  String get statusActiveProvider;

  /// No description provided for @statusNetworkState.
  ///
  /// In en, this message translates to:
  /// **'Internet Connection'**
  String get statusNetworkState;

  /// No description provided for @statusPermissionsState.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get statusPermissionsState;

  /// No description provided for @statusQualityState.
  ///
  /// In en, this message translates to:
  /// **'Quality Level'**
  String get statusQualityState;

  /// No description provided for @statusApiUsage.
  ///
  /// In en, this message translates to:
  /// **'API Usage (Session / Total)'**
  String get statusApiUsage;

  /// No description provided for @statusCreditsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining Credit / Plan'**
  String get statusCreditsRemaining;

  /// No description provided for @statusCreditsByok.
  ///
  /// In en, this message translates to:
  /// **'Personal API Key (Direct Billing)'**
  String get statusCreditsByok;

  /// No description provided for @statusCreditsOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On-Device (No Cloud Billing)'**
  String get statusCreditsOnDevice;

  /// No description provided for @statusUsageSummary.
  ///
  /// In en, this message translates to:
  /// **'{requests} requests • {minutes} min audio'**
  String statusUsageSummary(int requests, String minutes);

  /// No description provided for @screenPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Settings'**
  String get screenPrivacyTitle;

  /// No description provided for @privacyCloudConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud Audio Processing Consent'**
  String get privacyCloudConsentTitle;

  /// No description provided for @privacyCloudConsentDesc.
  ///
  /// In en, this message translates to:
  /// **'Before sending audio chunks to {provider}, Matnbebin informs you clearly. Audio is processed transiently in memory and never saved to disk.'**
  String privacyCloudConsentDesc(String provider);

  /// No description provided for @privacyDisableCloud.
  ///
  /// In en, this message translates to:
  /// **'Disable Cloud AI'**
  String get privacyDisableCloud;

  /// No description provided for @privacyTranscriptSaving.
  ///
  /// In en, this message translates to:
  /// **'Save Transcript History'**
  String get privacyTranscriptSaving;

  /// No description provided for @privacyTranscriptOffByDefault.
  ///
  /// In en, this message translates to:
  /// **'Disabled by default for privacy.'**
  String get privacyTranscriptOffByDefault;

  /// No description provided for @privacySaveMode.
  ///
  /// In en, this message translates to:
  /// **'What to Save'**
  String get privacySaveMode;

  /// No description provided for @privacySaveOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original Only'**
  String get privacySaveOriginal;

  /// No description provided for @privacySaveTranslated.
  ///
  /// In en, this message translates to:
  /// **'Translated Only'**
  String get privacySaveTranslated;

  /// No description provided for @privacySaveBoth.
  ///
  /// In en, this message translates to:
  /// **'Both Original & Translated'**
  String get privacySaveBoth;

  /// No description provided for @privacyClearTemp.
  ///
  /// In en, this message translates to:
  /// **'Clear Temporary Data'**
  String get privacyClearTemp;

  /// No description provided for @privacyClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete Saved History'**
  String get privacyClearHistory;

  /// No description provided for @privacyPolicySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy Summary'**
  String get privacyPolicySummaryTitle;

  /// No description provided for @privacyPolicySummaryBody.
  ///
  /// In en, this message translates to:
  /// **'Matnbebin minimizes data collection: API keys reside solely in Android Keystore / iOS Keychain, logs redact credentials, transcripts stay disabled unless enabled, and Cloud audio leaves the device only with your consent.'**
  String get privacyPolicySummaryBody;

  /// No description provided for @screenHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcript History'**
  String get screenHistoryTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved transcripts. Enable history saving in Privacy Settings if you want to keep captions.'**
  String get historyEmpty;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search saved transcripts...'**
  String get historySearchHint;

  /// No description provided for @screenHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get screenHelpTitle;

  /// No description provided for @helpActivateTitle.
  ///
  /// In en, this message translates to:
  /// **'How to Activate Live Subtitles'**
  String get helpActivateTitle;

  /// No description provided for @helpPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Understanding Permissions'**
  String get helpPermissionsTitle;

  /// No description provided for @helpCloudVsDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI vs. On-Device AI'**
  String get helpCloudVsDeviceTitle;

  /// No description provided for @helpAndroidLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Android Capabilities & Limits'**
  String get helpAndroidLimitsTitle;

  /// No description provided for @helpIosLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'iOS Capabilities & Limits'**
  String get helpIosLimitsTitle;

  /// No description provided for @helpDataUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'Mobile Data & Battery Guide'**
  String get helpDataUsageTitle;

  /// No description provided for @helpAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Customizing Subtitle Appearance'**
  String get helpAppearanceTitle;

  /// No description provided for @helpFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently Asked Questions'**
  String get helpFaqTitle;

  /// No description provided for @helpTroubleshootTitle.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting'**
  String get helpTroubleshootTitle;

  /// No description provided for @screenSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'General Settings'**
  String get screenSettingsTitle;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsActivationMode.
  ///
  /// In en, this message translates to:
  /// **'Activation Mode'**
  String get settingsActivationMode;

  /// No description provided for @settingsBatterySaver.
  ///
  /// In en, this message translates to:
  /// **'Battery Saver'**
  String get settingsBatterySaver;

  /// No description provided for @settingsBatterySaverDesc.
  ///
  /// In en, this message translates to:
  /// **'Limits background processing and reduces Cloud request cadence.'**
  String get settingsBatterySaverDesc;

  /// No description provided for @settingsCellularWarning.
  ///
  /// In en, this message translates to:
  /// **'Mobile Data Warning'**
  String get settingsCellularWarning;

  /// No description provided for @settingsCellularWarningDesc.
  ///
  /// In en, this message translates to:
  /// **'Notify and allow pausing when switching from Wi-Fi to cellular.'**
  String get settingsCellularWarningDesc;

  /// No description provided for @settingsNonEssentialNotifs.
  ///
  /// In en, this message translates to:
  /// **'Non-Essential Notifications'**
  String get settingsNonEssentialNotifs;

  /// No description provided for @settingsNonEssentialNotifsDesc.
  ///
  /// In en, this message translates to:
  /// **'Optional status tips. Critical service and error alerts remain active.'**
  String get settingsNonEssentialNotifsDesc;

  /// No description provided for @settingsLinksSection.
  ///
  /// In en, this message translates to:
  /// **'Configuration & Tools'**
  String get settingsLinksSection;

  /// No description provided for @screenAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Matnbebin'**
  String get screenAboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Matnbebin is built with Clean Architecture, provider-agnostic AI adapters, and strict Privacy by Design for real-world live subtitle generation.'**
  String get aboutDescription;

  /// No description provided for @screenErrorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Error & Recovery'**
  String get screenErrorsTitle;

  /// No description provided for @errorsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recent errors. All systems operating normally.'**
  String get errorsEmpty;

  /// No description provided for @errorNoAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'No Audio Detected'**
  String get errorNoAudioTitle;

  /// No description provided for @errorNoAudioMsg.
  ///
  /// In en, this message translates to:
  /// **'This app may block internal playback capture or playback is muted. Switch to Microphone mode or play media.'**
  String get errorNoAudioMsg;

  /// No description provided for @errorPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission Required'**
  String get errorPermissionDeniedTitle;

  /// No description provided for @errorPermissionDeniedMsg.
  ///
  /// In en, this message translates to:
  /// **'A required permission was declined. Grant it in Settings or switch to a supported mode.'**
  String get errorPermissionDeniedMsg;

  /// No description provided for @errorOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'No Internet Connection'**
  String get errorOfflineTitle;

  /// No description provided for @errorOfflineMsg.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI needs an active connection. Reconnect or switch to On-Device AI.'**
  String get errorOfflineMsg;

  /// No description provided for @errorApiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Service Error'**
  String get errorApiTitle;

  /// No description provided for @errorApiMsg.
  ///
  /// In en, this message translates to:
  /// **'Check your API key, model name, or quota in AI Provider Management.'**
  String get errorApiMsg;

  /// No description provided for @errorThermalTitle.
  ///
  /// In en, this message translates to:
  /// **'Device Warming Up'**
  String get errorThermalTitle;

  /// No description provided for @errorThermalMsg.
  ///
  /// In en, this message translates to:
  /// **'Processing pace was automatically reduced to protect device temperature and battery.'**
  String get errorThermalMsg;

  /// No description provided for @errorCellularSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switched to Mobile Data'**
  String get errorCellularSwitchTitle;

  /// No description provided for @errorCellularSwitchMsg.
  ///
  /// In en, this message translates to:
  /// **'Live Cloud subtitles consume mobile data. Continue or pause processing.'**
  String get errorCellularSwitchMsg;

  /// No description provided for @consentModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow Cloud Audio Processing?'**
  String get consentModalTitle;

  /// No description provided for @consentModalBody.
  ///
  /// In en, this message translates to:
  /// **'To transcribe and translate speech in Cloud mode, active speech segments are sent securely over HTTPS to {provider}. Silence is filtered locally and audio is not stored on device.'**
  String consentModalBody(String provider);

  /// No description provided for @consentAccept.
  ///
  /// In en, this message translates to:
  /// **'I Understand & Allow'**
  String get consentAccept;

  /// No description provided for @consentUseOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Use On-Device Instead'**
  String get consentUseOnDevice;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
