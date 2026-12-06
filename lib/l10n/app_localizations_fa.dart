// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appName => 'Matnbebin';

  @override
  String get appTagline => 'زیرنویس زنده هوشمند و ترجمه بلادرنگ';

  @override
  String get navHome => 'خانه';

  @override
  String get navStatus => 'وضعیت';

  @override
  String get navHistory => 'تاریخچه';

  @override
  String get navSettings => 'تنظیمات';

  @override
  String get actionContinue => 'ادامه';

  @override
  String get actionSkip => 'رد شدن';

  @override
  String get actionBack => 'بازگشت';

  @override
  String get actionDone => 'تأیید';

  @override
  String get actionSave => 'ذخیره';

  @override
  String get actionCancel => 'انصراف';

  @override
  String get actionRetry => 'تلاش مجدد';

  @override
  String get actionStop => 'توقف';

  @override
  String get actionResetDefaults => 'بازگشت به پیش‌فرض';

  @override
  String get actionEnable => 'فعال‌سازی';

  @override
  String get actionGrantPermission => 'اعطای مجوز';

  @override
  String get actionOpenSettings => 'باز کردن تنظیمات';

  @override
  String get actionTestConnection => 'تست اتصال';

  @override
  String get actionDelete => 'حذف';

  @override
  String get actionClearAll => 'پاک‌کردن همه';

  @override
  String get actionCopy => 'کپی';

  @override
  String get actionSetMinVolume => 'تنظیم حداقل صدا (سطح ۱)';

  @override
  String get statusReady => 'آماده';

  @override
  String get statusProcessing => 'در حال پردازش';

  @override
  String get statusListening => 'در حال شنیدن';

  @override
  String get statusPaused => 'متوقف موقت';

  @override
  String get statusWarning => 'هشدار';

  @override
  String get statusError => 'خطا';

  @override
  String get statusStopped => 'خاموش';

  @override
  String get statusConnected => 'متصل';

  @override
  String get statusDisconnected => 'قطع';

  @override
  String get statusOffline => 'آفلاین';

  @override
  String get homeStartSubtitles => 'روشن‌کردن زیرنویس';

  @override
  String get homeStopSubtitles => 'خاموش‌کردن زیرنویس';

  @override
  String get homePauseSubtitles => 'توقف موقت';

  @override
  String get homeResumeSubtitles => 'ادامه';

  @override
  String get homeTargetLanguage => 'زبان مقصد';

  @override
  String get homeAiMode => 'حالت هوش مصنوعی';

  @override
  String get homeAppearanceShortcut => 'ظاهر زیرنویس';

  @override
  String get homePermissionsSummary => 'وضعیت مجوزها';

  @override
  String get homeConnectionSummary => 'وضعیت اتصال';

  @override
  String get homeAdvancedSettings => 'تنظیمات پیشرفته';

  @override
  String get homeLivePreviewLabel => 'خروجی زنده زیرنویس';

  @override
  String get homeNoActiveSubtitles =>
      'برای شروع تشخیص گفتار و ترجمه زنده، دکمه روشن‌کردن زیرنویس را لمس کنید.';

  @override
  String homeDetectedLangLabel(String lang) {
    return 'زبان شناسایی‌شده: $lang';
  }

  @override
  String get homePermissionsOk => 'مجوزهای لازم آماده';

  @override
  String get homePermissionsAttention => 'نیاز به بررسی';

  @override
  String get homeAutoStartBanner => 'همگام‌سازی خودکار با پخش ویدیو فعال است';

  @override
  String get homeIosStartBroadcastBtn => 'شروع ضبط صدای سیستم (iOS)';

  @override
  String get homeIosStartPipBtn => 'باز کردن پنجره شناور PiP';

  @override
  String get homeIosInAppMicBtn => 'شروع زیرنویس زنده درون‌برنامه‌ای';

  @override
  String get aiModeCloud => 'هوش مصنوعی ابری (Cloud)';

  @override
  String get aiModeOnDevice => 'پردازش روی دستگاه (On-Device)';

  @override
  String get qualityFast => 'فوق سریع و زنده';

  @override
  String get qualityBalanced => 'متعادل (Balanced)';

  @override
  String get qualityAccurate => 'فوق دقیق';

  @override
  String get styleSmartNatural => 'ترجمه هوشمند طبیعی';

  @override
  String get styleNatural => 'طبیعی';

  @override
  String get styleFormal => 'رسمی';

  @override
  String get styleFaithful => 'وفادار به متن';

  @override
  String get styleSpecialist => 'تخصصی';

  @override
  String get outputOriginal => 'فقط متن اصلی';

  @override
  String get outputTranslated => 'فقط ترجمه';

  @override
  String get outputBilingual => 'دوزبانه (اصلی + ترجمه)';

  @override
  String get themeDark => 'تیره';

  @override
  String get themeLight => 'روشن';

  @override
  String get themeAuto => 'خودکار (سیستم)';

  @override
  String get activationAuto => 'شروع خودکار هنگام پخش ویدیو';

  @override
  String get activationManual => 'شروع دستی';

  @override
  String get activationOff => 'خاموش‌سازی کامل';

  @override
  String get posTop => 'بالا';

  @override
  String get posMiddle => 'وسط';

  @override
  String get posBottom => 'پایین';

  @override
  String get posCustom => 'موقعیت سفارشی';

  @override
  String get langAutoDetect => 'تشخیص خودکار';

  @override
  String get langEnglish => 'انگلیسی (English)';

  @override
  String get langPersian => 'فارسی';

  @override
  String get langArabic => 'عربی';

  @override
  String get langTurkish => 'ترکی استانبولی';

  @override
  String get langFrench => 'فرانسوی';

  @override
  String get langGerman => 'آلمانی';

  @override
  String get langSpanish => 'اسپانیایی';

  @override
  String get langRussian => 'روسی';

  @override
  String get langJapanese => 'ژاپنی';

  @override
  String get langKorean => 'کره‌ای';

  @override
  String get langChinese => 'چینی';

  @override
  String get langConfirmTitle => 'تأیید زبان گفتار';

  @override
  String langConfirmBody(int confidence) {
    return 'اطمینان تشخیص زبان پایین است ($confidence٪). برای دقت بیشتر، زبان گفتار را انتخاب کنید.';
  }

  @override
  String get appSwitchTitle => 'تغییر برنامه';

  @override
  String get appSwitchPrompt =>
      'آیا می‌خواهید زیرنویس در برنامه جدید نیز فعال شود؟';

  @override
  String get appSwitchYesContinue => 'بله، ادامه بده';

  @override
  String get appSwitchNo => 'خیر';

  @override
  String get appSwitchTurnOffAll => 'خاموش‌کردن کامل زیرنویس';

  @override
  String onboardingStepOf(int current, int total) {
    return 'مرحله $current از $total';
  }

  @override
  String get onboardingWelcomeTitle => 'به Matnbebin خوش آمدید';

  @override
  String get onboardingWelcomeDesc =>
      'تشخیص گفتار زنده و ترجمه طبیعی متناسب با لحن گوینده، با تمرکز بر خوانایی، مصرف بهینه و حریم خصوصی.';

  @override
  String get onboardingUiLangTitle => 'انتخاب زبان رابط کاربری';

  @override
  String get onboardingUiLangDesc =>
      'به‌صورت پیش‌فرض از زبان سیستم استفاده می‌شود و هر زمان می‌توانید آن را تغییر دهید.';

  @override
  String get onboardingTargetLangTitle => 'انتخاب زبان مقصد زیرنویس';

  @override
  String get onboardingTargetLangDesc =>
      'زبانی را انتخاب کنید که می‌خواهید گفتار ویدیوها به آن ترجمه شود.';

  @override
  String get onboardingAiModeTitle => 'انتخاب حالت پردازش هوش مصنوعی';

  @override
  String get onboardingAiModeDesc =>
      'حالت Cloud کیفیت بالاتری دارد (نیازمند اینترنت و رضایت شما). حالت On-Device ارسال داده را کاهش می‌دهد.';

  @override
  String get onboardingGeminiTitle => 'اتصال کلید جمنای (Gemini API)';

  @override
  String get onboardingGeminiDesc =>
      'از لینک زیر وارد بخش کلیدهای Google AI Studio شوید، کلید جمنای خود را بردارید و همین‌جا وارد و ذخیره کنید تا ترجمه زنده فعال شود.';

  @override
  String get onboardingGeminiGetKeyBtn =>
      'دریافت کلید جمنای از Google AI Studio';

  @override
  String get onboardingGeminiCopyLinkBtn => 'کپی لینک';

  @override
  String get onboardingGeminiUrlCopied => 'لینک دریافت کلید جمنای کپی شد.';

  @override
  String get onboardingGeminiSaveAndTest => 'ذخیره و بررسی اتصال';

  @override
  String get onboardingGeminiOnDeviceNote =>
      'شما حالت پردازش روی دستگاه را انتخاب کرده‌اید؛ می‌توانید این مرحله را رد کنید یا کلید جمنای را به‌عنوان پشتیبان ابری ثبت کنید.';

  @override
  String get onboardingPermissionsIntroTitle => 'معرفی مجوزهای ضروری';

  @override
  String get onboardingPermissionsIntroDesc =>
      'Matnbebin تنها مجوزهای لازم برای دریافت صدا و نمایش زیرنویس را درخواست می‌کند و دلیل هر کدام را توضیح می‌دهد.';

  @override
  String get onboardingPermissionsRequestTitle => 'تنظیم مجوزهای دستگاه';

  @override
  String get onboardingPermissionsRequestDesc =>
      'در صورت رد هر مجوز، برنامه متوقف نمی‌شود و مسیر جایگزین مجاز را ارائه می‌دهد.';

  @override
  String get onboardingCompatibilityTitle => 'بررسی سازگاری دستگاه';

  @override
  String get onboardingCompatibilityDesc =>
      'قابلیت‌های واقعی پشتیبانی‌شده روی نسخه سیستم‌عامل و دستگاه شما در ادامه آمده است.';

  @override
  String get onboardingGuideTitle => 'راهنمای فعال‌سازی زیرنویس';

  @override
  String get onboardingGuideDescAndroid =>
      'دکمه روشن‌کردن زیرنویس را بزنید، مجوز دریافت صدای سیستم را تأیید کنید و کادر زیرنویس را در جای دلخواه قرار دهید.';

  @override
  String get onboardingGuideDescIos =>
      'در iOS نمایش روی سایر برنامه‌ها مجاز نیست؛ از System Screen Broadcast همراه با Picture-in-Picture یا حالت زنده درون برنامه استفاده کنید.';

  @override
  String get screenAppearanceTitle => 'تنظیمات ظاهر زیرنویس';

  @override
  String get appearanceFontSize => 'اندازه فونت';

  @override
  String get appearanceWidth => 'عرض کادر زیرنویس';

  @override
  String get appearanceTextColor => 'رنگ متن';

  @override
  String get appearanceOriginalColor => 'رنگ متن اصلی (حالت دوزبانه)';

  @override
  String get appearanceTranslatedColor => 'رنگ متن ترجمه‌شده';

  @override
  String get appearanceBgColor => 'رنگ پس‌زمینه';

  @override
  String get appearanceBgOpacity => 'شفافیت پس‌زمینه';

  @override
  String get appearanceLines => 'تعداد خطوط';

  @override
  String get appearanceTwoLines => '۲ خط';

  @override
  String get appearanceThreeLines => '۳ خط';

  @override
  String get appearancePosition => 'محل نمایش';

  @override
  String get appearanceSafeMargin => 'حاشیه امن';

  @override
  String get appearanceLockPosition => 'قفل‌کردن موقعیت زیرنویس';

  @override
  String get appearanceLivePreview => 'پیش‌نمایش زنده';

  @override
  String get appearancePreviewOriginal =>
      'Let us check how this looks over a live video.';

  @override
  String get appearancePreviewTranslated =>
      'بیایید ببینیم این زیرنویس روی ویدیو چطور دیده می‌شود.';

  @override
  String get appearanceIosNote =>
      'در iOS تنظیمات ظاهر روی زیرنویس درون‌برنامه‌ای و پنجره PiP اعمال می‌شود؛ نمایش مستقیم روی سایر برنامه‌ها توسط iOS مسدود است.';

  @override
  String get screenLanguagesTitle => 'تنظیمات زبان';

  @override
  String get languagesUiLabel => 'زبان رابط کاربری';

  @override
  String get languagesSourceLabel => 'زبان گفتار (مبدأ)';

  @override
  String get languagesTargetLabel => 'زبان مقصد ترجمه';

  @override
  String get languagesOutputModeLabel => 'حالت خروجی زیرنویس';

  @override
  String get languagesMoreSoon =>
      'ساختار زبان‌ها ماژولار است و زبان‌های جدید به‌سادگی اضافه می‌شوند.';

  @override
  String get screenAiSettingsTitle => 'تنظیمات هوش مصنوعی';

  @override
  String get aiProcessingMode => 'حالت پردازش';

  @override
  String get aiQualityTier => 'سطح کیفیت';

  @override
  String get aiTranslationStyle => 'سبک ترجمه';

  @override
  String get aiProfanityFilter => 'سانسور کلمات نامناسب';

  @override
  String get aiProfanityFilterDesc =>
      'به‌صورت پیش‌فرض خاموش است تا ترجمه بدون سانسور و وفادار به لحن گوینده باشد.';

  @override
  String get aiOnDeviceUnsupportedNotice =>
      'پشتیبانی تشخیص گفتار آفلاین در این دستگاه محدود است. می‌توانید به حالت Cloud تغییر دهید یا از ترجمه متنی آفلاین ML Kit استفاده کنید.';

  @override
  String get aiSwitchToCloud => 'تغییر به Cloud AI';

  @override
  String get aiDownloadMlKitModels => 'آماده‌سازی بسته‌های ترجمه آفلاین';

  @override
  String get screenProvidersTitle => 'مدیریت Providerها و API';

  @override
  String get providersActiveSpeech => 'Provider تشخیص گفتار';

  @override
  String get providersActiveTranslation => 'Provider ترجمه';

  @override
  String get providersApiKeyLabel => 'کلید API';

  @override
  String get providersApiKeyStored =>
      'کلید به‌صورت امن در حافظه رمزنگاری‌شده سیستم ذخیره شده است';

  @override
  String get providersApiKeyHint =>
      'کلید API خود را وارد کنید (هرگز در لاگ ثبت نمی‌شود)';

  @override
  String get providersRemoveKey => 'حذف کلید';

  @override
  String get providersModelLabel => 'مدل انتخابی';

  @override
  String get providersEndpointLabel => 'آدرس Endpoint';

  @override
  String providersTestSuccess(int latencyMs) {
    return 'اتصال برقرار و تأیید شد ($latencyMs میلی‌ثانیه)';
  }

  @override
  String providersTestFailed(String reason) {
    return 'خطا در اتصال: $reason';
  }

  @override
  String get providersManagedGatewayTitle =>
      'درگاه مدیریت‌شده Matnbebin (نسخه آینده)';

  @override
  String get providersManagedGatewayDesc =>
      'آماده برای اتصال به سرور اختصاصی، کلید مدیریت‌شده سمت سرور و اشتراک کاربران در فاز بعدی.';

  @override
  String get screenCompatibilityTitle => 'مجوزها و سازگاری دستگاه';

  @override
  String get compatAndroidPlayback =>
      'دریافت صدای داخلی برنامه‌ها (Android 10+)';

  @override
  String get compatAndroidPlaybackDesc =>
      'برنامه‌های دارای DRM یا تنظیم allowAudioPlaybackCapture=false دریافت صدا را مسدود می‌کنند؛ همچنین اندروید در ولوم ۰ خروجی صدای داخلی را صفر می‌کند (ولوم را حداقل ۱ درجه باز بگذارید یا هدفون وصل کنید).';

  @override
  String get compatOverlay => 'نمایش زیرنویس شناور روی برنامه‌ها';

  @override
  String get compatAppSwitch => 'تشخیص تغییر برنامه (اختیاری • Usage Access)';

  @override
  String get compatMediaSession =>
      'تشخیص Pause/Play ویدیو (اختیاری • Notification Access)';

  @override
  String get compatIosLimitationTitle => 'محدودیت‌های واقعی سیستم‌عامل iOS';

  @override
  String get compatIosLimitationBody =>
      'iOS اجازه نمایش پنجره روی برنامه‌های دیگر یا ضبط پنهان صدای آن‌ها را نمی‌دهد. مسیر مجاز شامل ReplayKit Screen Broadcast همراه با Picture-in-Picture، Live Activity و زیرنویس درون‌برنامه‌ای است.';

  @override
  String get compatMic => 'مجوز ضبط صدا (لازم برای صدای داخلی و میکروفون)';

  @override
  String get compatSpeech => 'تشخیص گفتار روی دستگاه';

  @override
  String get compatNotifications => 'اعلان‌های سرویس';

  @override
  String get screenStatusTitle => 'وضعیت پردازش';

  @override
  String get statusSubtitlesState => 'وضعیت زیرنویس';

  @override
  String get statusProcessingState => 'وضعیت پردازش';

  @override
  String get statusDetectedLanguage => 'زبان شناسایی‌شده';

  @override
  String get statusTargetLanguage => 'زبان مقصد';

  @override
  String get statusActiveProvider => 'Provider فعال';

  @override
  String get statusNetworkState => 'وضعیت اینترنت';

  @override
  String get statusPermissionsState => 'وضعیت مجوزها';

  @override
  String get statusQualityState => 'سطح کیفیت';

  @override
  String get statusApiUsage => 'مصرف API (جلسه / کل)';

  @override
  String get statusCreditsRemaining => 'اعتبار باقی‌مانده / طرح';

  @override
  String get statusCreditsByok =>
      'کلید شخصی کاربر (محاسبه مستقیم در حساب Provider)';

  @override
  String get statusCreditsOnDevice => 'پردازش روی دستگاه (بدون هزینه ابری)';

  @override
  String statusUsageSummary(int requests, String minutes) {
    return '$requests درخواست • $minutes دقیقه صوت';
  }

  @override
  String get screenPrivacyTitle => 'تنظیمات حریم خصوصی';

  @override
  String get privacyCloudConsentTitle => 'رضایت ارسال صدا به Cloud';

  @override
  String privacyCloudConsentDesc(String provider) {
    return 'پیش از ارسال قطعات صوتی به $provider، اطلاع‌رسانی شفاف انجام می‌شود. صدا فقط در حافظه موقت پردازش و بلافاصله حذف می‌شود.';
  }

  @override
  String get privacyDisableCloud => 'غیرفعال‌سازی Cloud AI';

  @override
  String get privacyTranscriptSaving => 'ذخیره تاریخچه متن‌ها';

  @override
  String get privacyTranscriptOffByDefault =>
      'به‌صورت پیش‌فرض برای حفظ حریم خصوصی خاموش است.';

  @override
  String get privacySaveMode => 'نوع ذخیره‌سازی';

  @override
  String get privacySaveOriginal => 'فقط متن اصلی';

  @override
  String get privacySaveTranslated => 'فقط متن ترجمه‌شده';

  @override
  String get privacySaveBoth => 'هر دو (اصلی و ترجمه)';

  @override
  String get privacyClearTemp => 'پاک‌کردن داده‌های موقت';

  @override
  String get privacyClearHistory => 'حذف کامل تاریخچه';

  @override
  String get privacyPolicySummaryTitle => 'خلاصه سیاست حریم خصوصی';

  @override
  String get privacyPolicySummaryBody =>
      'در Matnbebin کلیدهای API تنها در Keystore / Keychain ذخیره می‌شوند، لاگ‌ها اطلاعات حساس را حذف می‌کنند، تاریخچه به‌صورت پیش‌فرض خاموش است و هیچ صدایی بدون رضایت شما به Cloud ارسال نمی‌شود.';

  @override
  String get screenHistoryTitle => 'تاریخچه متن‌ها';

  @override
  String get historyEmpty =>
      'متنی ذخیره نشده است. در صورت نیاز می‌توانید ذخیره تاریخچه را از تنظیمات حریم خصوصی فعال کنید.';

  @override
  String get historySearchHint => 'جستجو در تاریخچه زیرنویس‌ها...';

  @override
  String get screenHelpTitle => 'راهنما و پشتیبانی';

  @override
  String get helpActivateTitle => 'راهنمای فعال‌سازی زیرنویس';

  @override
  String get helpPermissionsTitle => 'راهنمای مجوزها';

  @override
  String get helpCloudVsDeviceTitle => 'تفاوت Cloud AI و پردازش On-Device';

  @override
  String get helpAndroidLimitsTitle => 'امکانات و محدودیت‌های Android';

  @override
  String get helpIosLimitsTitle => 'امکانات و محدودیت‌های iOS';

  @override
  String get helpDataUsageTitle => 'مدیریت مصرف اینترنت و باتری';

  @override
  String get helpAppearanceTitle => 'تنظیم ظاهر و جابه‌جایی زیرنویس';

  @override
  String get helpFaqTitle => 'سوالات متداول (FAQ)';

  @override
  String get helpTroubleshootTitle => 'عیب‌یابی سریع';

  @override
  String get screenSettingsTitle => 'تنظیمات عمومی';

  @override
  String get settingsTheme => 'ظاهر و تم';

  @override
  String get settingsActivationMode => 'حالت فعال‌سازی';

  @override
  String get settingsBatterySaver => 'حالت صرفه‌جویی باتری (Battery Saver)';

  @override
  String get settingsBatterySaverDesc =>
      'کاهش پردازش‌های غیرضروری و محدودکردن نرخ درخواست‌های ابری.';

  @override
  String get settingsCellularWarning => 'هشدار مصرف اینترنت موبایل';

  @override
  String get settingsCellularWarningDesc =>
      'نمایش هشدار و امکان توقف هنگام تغییر اتصال از Wi-Fi به اینترنت همراه.';

  @override
  String get settingsNonEssentialNotifs => 'اعلان‌های غیرضروری';

  @override
  String get settingsNonEssentialNotifsDesc =>
      'نکات و یادآوری‌های اختیاری؛ اعلان‌های مهم سرویس و خطا همیشه فعال می‌مانند.';

  @override
  String get settingsLinksSection => 'بخش‌های تخصصی';

  @override
  String get screenAboutTitle => 'درباره Matnbebin';

  @override
  String aboutVersion(String version) {
    return 'نسخه $version';
  }

  @override
  String get aboutDescription =>
      'Matnbebin با معماری لایه‌بندی‌شده تمیز، پشتیبانی مستقل از Providerها و رویکرد Privacy by Design برای ارائه زیرنویس زنده واقعی طراحی شده است.';

  @override
  String get screenErrorsTitle => 'مدیریت خطا و بازیابی';

  @override
  String get errorsEmpty => 'خطای فعالی ثبت نشده است. همه‌چیز پایدار است.';

  @override
  String get errorNoAudioTitle => 'صدایی دریافت نشد';

  @override
  String get errorNoAudioMsg =>
      'ممکن است برنامه در حال پخش اجازه ضبط صدا ندهد یا صدا قطع باشد. به حالت میکروفون تغییر دهید یا پخش را بررسی کنید.';

  @override
  String get errorPermissionDeniedTitle => 'مجوز لازم صادر نشده است';

  @override
  String get errorPermissionDeniedMsg =>
      'یکی از مجوزهای مورد نیاز رد شده است. از بخش تنظیمات مجوز را فعال کنید یا از حالت جایگزین استفاده کنید.';

  @override
  String get errorOfflineTitle => 'اتصال اینترنت برقرار نیست';

  @override
  String get errorOfflineMsg =>
      'حالت Cloud نیازمند اینترنت است. اتصال را بررسی کنید یا به حالت On-Device بروید.';

  @override
  String get errorApiTitle => 'خطای سرویس هوش مصنوعی';

  @override
  String get errorApiMsg =>
      'کلید API، نام مدل یا اعتبار سرویس را در بخش مدیریت Providerها بررسی کنید.';

  @override
  String get errorThermalTitle => 'افزایش دمای دستگاه';

  @override
  String get errorThermalMsg =>
      'برای جلوگیری از داغ‌شدن و فشار به باتری، سرعت پردازش به‌صورت خودکار تعدیل شد.';

  @override
  String get errorCellularSwitchTitle => 'تغییر به اینترنت موبایل';

  @override
  String get errorCellularSwitchMsg =>
      'پردازش ابری مصرف داده دارد. می‌توانید ادامه دهید یا پردازش را متوقف کنید.';

  @override
  String get consentModalTitle => 'اجازه پردازش صوت در Cloud';

  @override
  String consentModalBody(String provider) {
    return 'برای تبدیل گفتار به متن و ترجمه در حالت ابری، تنها بخش‌های دارای گفتار به‌صورت امن (HTTPS) به $provider ارسال می‌شوند. سکوت به‌صورت محلی حذف می‌شود و فایل صوتی روی دستگاه ذخیره نمی‌گردد.';
  }

  @override
  String get consentAccept => 'تأیید و ادامه';

  @override
  String get consentUseOnDevice => 'استفاده از حالت روی دستگاه';
}
