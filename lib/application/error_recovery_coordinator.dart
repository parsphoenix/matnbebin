import '../domain/entities/enums.dart';
import '../domain/entities/platform_models.dart';
import '../domain/services/ai_contracts.dart';
import '../infrastructure/logging/secure_logger.dart';

/// Translates low-level technical errors into clear, actionable recovery cards.
class ErrorRecoveryCoordinator {
  ErrorRecoveryCoordinator({required this.logger});

  final SecureLogger logger;

  /// Converts an [AiProviderException] or native error into an [AppErrorRecord].
  AppErrorRecord buildRecord({
    required MatnbebinErrorCategory category,
    String? technicalDetail,
    bool isPersian = false,
  }) {
    final safeDetail =
        technicalDetail == null ? null : SecureLogger.redact(technicalDetail);
    logger.warning('Recovery', '${category.name}: ${safeDetail ?? "no detail"}');

    final copy = _copyFor(category, isPersian: isPersian);
    return AppErrorRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      category: category,
      title: copy.title,
      message: copy.message,
      suggestedAction: copy.action,
      isRecoverable: category != MatnbebinErrorCategory.osUnsupported,
      occurredAt: DateTime.now(),
      technicalDetail: safeDetail,
    );
  }

  /// Maps an arbitrary caught exception into a categorized [AppErrorRecord].
  AppErrorRecord fromException(Object error, {bool isPersian = false}) {
    if (error is AiProviderException) {
      return buildRecord(
        category: error.category,
        technicalDetail: error.message,
        isPersian: isPersian,
      );
    }
    return buildRecord(
      category: MatnbebinErrorCategory.providerError,
      technicalDetail: error.toString(),
      isPersian: isPersian,
    );
  }

  static ({String title, String message, String action}) _copyFor(
    MatnbebinErrorCategory cat, {
    required bool isPersian,
  }) {
    if (isPersian) {
      return switch (cat) {
        MatnbebinErrorCategory.noAudio => (
            title: 'صدایی دریافت نشد',
            message:
                'ممکن است برنامه پخش صدا را مسدود کرده یا صدا قطع باشد.',
            action: 'بررسی صدا یا تغییر به حالت میکروفون',
          ),
        MatnbebinErrorCategory.volumeMuted => (
            title: 'ولوم مدیای گوشی روی صفر است',
            message:
                'اندروید در صورت صفر کردن کامل ولوم مدیا، خروجی صدای داخلی را قطع می‌کند. برای ادامه زیرنویس حتی در سکوت، ولوم را حداقل ۱ درجه باز بگذارید یا هدفون متصل کنید.',
            action: 'تنظیم حداقل صدا (سطح ۱)',
          ),
        MatnbebinErrorCategory.permissionDenied => (
            title: 'نیاز به مجوز',
            message:
                'مجوز لازم صادر نشده است؛ بدون این مجوز فقط قابلیت‌های محدود فعال هستند.',
            action: 'اعطای مجوز از بخش سازگاری',
          ),
        MatnbebinErrorCategory.offline => (
            title: 'قطع ارتباط اینترنت',
            message: 'پردازش Cloud نیازمند اتصال پایدار اینترنت است.',
            action: 'بررسی اینترنت یا تغییر به حالت On-Device',
          ),
        MatnbebinErrorCategory.apiAuth => (
            title: 'خطای کلید API',
            message: 'کلید API معتبر نیست یا وارد نشده است.',
            action: 'بررسی کلید در مدیریت Providerها',
          ),
        MatnbebinErrorCategory.apiRateLimit => (
            title: 'محدودیت نرخ درخواست',
            message: 'تعداد درخواست‌ها موقتاً از حد مجاز سرویس عبور کرد.',
            action: 'تلاش خودکار با تأخیر هوشمند',
          ),
        MatnbebinErrorCategory.providerError => (
            title: 'اختلال سرویس هوش مصنوعی',
            message: 'پاسخ معتبری از سرویس انتخابی دریافت نشد.',
            action: 'تلاش مجدد یا تغییر Provider',
          ),
        MatnbebinErrorCategory.lowLanguageConfidence => (
            title: 'تشخیص زبان نامطمئن',
            message: 'زبان گفتار با اطمینان کافی تشخیص داده نشد.',
            action: 'انتخاب دستی زبان مبدأ',
          ),
        MatnbebinErrorCategory.translationError => (
            title: 'خطا در ترجمه',
            message: 'ترجمه این بخش با تأخیر یا خطا مواجه شد.',
            action: 'تلاش مجدد یا بررسی بسته آفلاین',
          ),
        MatnbebinErrorCategory.backgroundStopped => (
            title: 'توقف سرویس پس‌زمینه',
            message: 'سیستم‌عامل سرویس زیرنویس را متوقف کرد.',
            action: 'شروع مجدد زیرنویس',
          ),
        MatnbebinErrorCategory.unexpectedCrashRecovery => (
            title: 'بازیابی جلسه قبلی',
            message:
                'جلسه قبلی به‌طور غیرمنتظره بسته شد؛ تنظیمات شما حفظ شده است.',
            action: 'ادامه با تنظیمات ذخیره‌شده',
          ),
        MatnbebinErrorCategory.overlayRestricted => (
            title: 'محدودیت پنجره شناور',
            message: 'نمایش روی برنامه‌های دیگر در این سیستم مجاز یا فعال نیست.',
            action: 'استفاده از حالت درون‌برنامه‌ای یا PiP',
          ),
        MatnbebinErrorCategory.osUnsupported => (
            title: 'محدودیت سیستم‌عامل',
            message: 'این قابلیت توسط نسخه فعلی سیستم‌عامل پشتیبانی نمی‌شود.',
            action: 'مشاهده گزینه‌های مجاز دستگاه',
          ),
        MatnbebinErrorCategory.lowMemory => (
            title: 'کمبود حافظه دستگاه',
            message: 'حافظه آزاد کم است و نرخ پردازش کاهش داده شد.',
            action: 'استفاده از حالت Fast',
          ),
        MatnbebinErrorCategory.thermalThrottle => (
            title: 'افزایش دمای دستگاه',
            message: 'برای محافظت از دستگاه، سرعت پردازش تعدیل شد.',
            action: 'ادامه با حالت متعادل‌تر',
          ),
        MatnbebinErrorCategory.cellularSwitch => (
            title: 'تغییر به اینترنت موبایل',
            message: 'اتصال از Wi-Fi به اینترنت همراه تغییر کرد.',
            action: 'ادامه یا توقف مصرف داده',
          ),
      };
    }

    return switch (cat) {
      MatnbebinErrorCategory.noAudio => (
          title: 'No Audio Received',
          message:
              'The target app may block internal playback capture or audio is muted.',
          action: 'Check volume or switch to Microphone mode',
        ),
      MatnbebinErrorCategory.volumeMuted => (
          title: 'Media Volume Muted (0)',
          message:
              'Android mutes internal AudioPlaybackCapture when media volume is 0. Keep media volume at least 1 step above 0 (or use muted/unworn earphones).',
          action: 'Set Minimum Volume (Level 1)',
        ),
      MatnbebinErrorCategory.permissionDenied => (
          title: 'Permission Declined',
          message:
              'A requested permission was denied; running with permitted fallback features.',
          action: 'Review permissions in Compatibility',
        ),
      MatnbebinErrorCategory.offline => (
          title: 'Internet Disconnected',
          message: 'Cloud AI processing requires an active network connection.',
          action: 'Reconnect or switch to On-Device mode',
        ),
      MatnbebinErrorCategory.apiAuth => (
          title: 'API Key Rejected',
          message: 'Your API key is missing or unauthorized by the provider.',
          action: 'Update key in AI Provider Management',
        ),
      MatnbebinErrorCategory.apiRateLimit => (
          title: 'Rate Limit Reached',
          message: 'Too many requests were sent in a short burst.',
          action: 'Backing off automatically',
        ),
      MatnbebinErrorCategory.providerError => (
          title: 'Provider Request Failed',
          message: 'The active AI provider returned an unexpected error.',
          action: 'Retry or switch provider',
        ),
      MatnbebinErrorCategory.lowLanguageConfidence => (
          title: 'Uncertain Spoken Language',
          message: 'Auto-detection confidence is low for this clip.',
          action: 'Select spoken language manually',
        ),
      MatnbebinErrorCategory.translationError => (
          title: 'Translation Unavailable',
          message: 'Could not translate this segment right now.',
          action: 'Retry or verify offline language pack',
        ),
      MatnbebinErrorCategory.backgroundStopped => (
          title: 'Background Service Stopped',
          message: 'The OS terminated the background capture session.',
          action: 'Restart live subtitles',
        ),
      MatnbebinErrorCategory.unexpectedCrashRecovery => (
          title: 'Recovered Previous Session',
          message:
              'The previous session closed unexpectedly. Your settings were preserved.',
          action: 'Resume safely',
        ),
      MatnbebinErrorCategory.overlayRestricted => (
          title: 'Overlay Restricted',
          message: 'Floating overlay is disabled or prohibited by the OS.',
          action: 'Enable permission or use In-App / PiP display',
        ),
      MatnbebinErrorCategory.osUnsupported => (
          title: 'OS Limitation',
          message: 'This capability is not exposed by the current OS version.',
          action: 'Use supported platform mode',
        ),
      MatnbebinErrorCategory.lowMemory => (
          title: 'Low Memory Warning',
          message: 'Free RAM is low; Matnbebin reduced processing frequency.',
          action: 'Stay on Fast quality',
        ),
      MatnbebinErrorCategory.thermalThrottle => (
          title: 'Thermal Protection Active',
          message: 'Device temperature rose; processing pace was stepped down.',
          action: 'Continue throttled or pause briefly',
        ),
      MatnbebinErrorCategory.cellularSwitch => (
          title: 'Switched to Cellular Data',
          message: 'Connection moved from Wi-Fi to mobile data.',
          action: 'Continue or pause Cloud processing',
        ),
    };
  }
}
