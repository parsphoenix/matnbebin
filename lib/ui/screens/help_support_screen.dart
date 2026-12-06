import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Help, FAQ, and troubleshooting grounded strictly in real OS capabilities.
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    final sections = isFa ? _persianSections(l10n) : _englishSections(l10n);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenHelpTitle)),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, idx) {
          final item = sections[idx];
          return MatnbebinCard(
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              title: Text(
                item.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              iconColor: MatnbebinColors.orangeAccent,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    item.body,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<({String title, String body})> _englishSections(AppLocalizations l10n) {
    return [
      (
        title: l10n.helpActivateTitle,
        body:
            '1. Choose your target language and AI mode on Home.\n2. Configure a Cloud API key (or prepare On-Device speech + ML Kit offline packs).\n3. Tap Start Subtitles and approve the system capture prompt.',
      ),
      (
        title: l10n.helpPermissionsTitle,
        body:
            'Microphone is used for fallback or in-app speech capture. Overlay (Android) lets Matnbebin float subtitles over videos. Notifications keep the foreground service controllable. Usage Access (optional, Android) enables Play-compliant app-switch prompts.',
      ),
      (
        title: l10n.helpCloudVsDeviceTitle,
        body:
            'Cloud AI offers stronger accuracy, language detection, and contextual tone translation on any phone, requiring internet, consent, and an API key. On-Device AI reduces external data sharing using native OS speech and ML Kit offline models when supported by your device.',
      ),
      (
        title: l10n.helpAndroidLimitsTitle,
        body:
            'Android 10+ supports AudioPlaybackCapture via MediaProjection. However, apps that declare allowAudioPlaybackCapture="false" or stream DRM-protected video block internal audio capture; Matnbebin detects silence and lets you switch to Microphone mode.',
      ),
      (
        title: l10n.helpIosLimitsTitle,
        body:
            'iOS strictly prohibits floating overlays over third-party apps and silent background capture. On iOS, use the ReplayKit Broadcast picker with Picture-in-Picture (PiP) subtitles, Live Activities, or In-App Live Mode.',
      ),
      (
        title: l10n.helpDataUsageTitle,
        body:
            'Matnbebin uses local Voice Activity Detection (VAD) so silence uses zero Cloud bandwidth. Enabling Battery Saver and Balanced/Fast quality reduces data and battery draw.',
      ),
      (
        title: l10n.helpAppearanceTitle,
        body:
            'Customize font size, width, text & background colors, opacity, 2 or 3 lines, and position in Subtitle Appearance. On Android, drag the floating overlay unless Position Lock is enabled.',
      ),
      (
        title: l10n.helpFaqTitle,
        body:
            'Q: Are transcripts saved automatically?\nA: No. Transcript saving is OFF by default.\n\nQ: Why did playback stop capturing in one app?\nA: That app likely enabled DRM or blocked playback capture.',
      ),
      (
        title: l10n.helpTroubleshootTitle,
        body:
            '• Test your API key in AI Provider Management.\n• Verify Microphone and Overlay permissions in Permissions & Compatibility.\n• Check Error & Recovery for exact status and Retry actions.',
      ),
    ];
  }

  List<({String title, String body})> _persianSections(AppLocalizations l10n) {
    return [
      (
        title: l10n.helpActivateTitle,
        body:
            '۱. زبان مقصد و حالت AI را در صفحه خانه انتخاب کنید.\n۲. کلید API ابری را در مدیریت Providerها ذخیره کنید (یا بسته‌های آفلاین On-Device را آماده نمایید).\n۳. دکمه روشن‌کردن زیرنویس را لمس کرده و مجوز ضبط را تأیید کنید.',
      ),
      (
        title: l10n.helpPermissionsTitle,
        body:
            'میکروفون برای دریافت صدا در حالت جایگزین یا درون‌برنامه‌ای است. مجوز نمایش روی برنامه‌ها (Android) کادر زیرنویس شناور را فعال می‌کند. اعلان‌ها کنترل سرویس پس‌زمینه را ممکن می‌سازند و Usage Access (اختیاری) تشخیص تغییر برنامه را بدون ریسک Google Play فراهم می‌کند.',
      ),
      (
        title: l10n.helpCloudVsDeviceTitle,
        body:
            'حالت Cloud دقت بالا و ترجمه طبیعی متناسب با لحن را روی همه گوشی‌ها ارائه می‌دهد اما نیازمند اینترنت، کلید API و رضایت شماست. حالت On-Device ارسال داده را کاهش می‌دهد و به توان سخت‌افزار و مدل‌های آفلاین دستگاه وابسته است.',
      ),
      (
        title: l10n.helpAndroidLimitsTitle,
        body:
            'در Android 10 به بالا، ضبط صدای داخلی از طریق AudioPlaybackCapture ممکن است؛ اما برنامه‌هایی که ضبط صدا را مسدود کرده یا محتوای DRM پخش می‌کنند، صدای خالی ارسال می‌کنند که در این حالت می‌توانید به حالت میکروفون تغییر دهید.',
      ),
      (
        title: l10n.helpIosLimitsTitle,
        body:
            'سیستم‌عامل iOS نمایش پنجره روی برنامه‌های دیگر و ضبط پنهان صدا را اجازه نمی‌دهد. در iOS از ReplayKit Screen Broadcast همراه با پنجره Picture-in-Picture، Live Activity یا حالت زنده درون برنامه استفاده کنید.',
      ),
      (
        title: l10n.helpDataUsageTitle,
        body:
            'Matnbebin سکوت را به‌صورت محلی فیلتر می‌کند تا در زمان سکوت اینترنتی مصرف نشود. با فعال‌سازی Battery Saver و حالت Balanced/Fast مصرف باتری و حجم اینترنت کاهش می‌یابد.',
      ),
      (
        title: l10n.helpAppearanceTitle,
        body:
            'اندازه فونت، عرض، رنگ متن اصلی و ترجمه، شفافیت پس‌زمینه، تعداد خطوط (۲ یا ۳) و موقعیت در بخش ظاهر زیرنویس قابل تنظیم است. در Android می‌توانید کادر شناور را جابه‌جا و قفل کنید.',
      ),
      (
        title: l10n.helpFaqTitle,
        body:
            'سوال: آیا متن‌ها خودکار ذخیره می‌شوند؟\nپاسخ: خیر، ذخیره تاریخچه به‌صورت پیش‌فرض خاموش است.\n\nسوال: چرا در یک برنامه خاص صدا دریافت نمی‌شود؟\nپاسخ: آن برنامه احتمالاً دارای DRM است یا ضبط صدای داخلی را بسته است.',
      ),
      (
        title: l10n.helpTroubleshootTitle,
        body:
            '• اتصال API را در بخش مدیریت Providerها تست کنید.\n• وضعیت مجوزها را در بخش سازگاری بررسی نمایید.\n• در صورت بروز مشکل، صفحه مدیریت خطا و بازیابی را ببینید.',
      ),
    ];
  }
}
