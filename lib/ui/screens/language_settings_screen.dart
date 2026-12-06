import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Configures UI language (EN/FA/System), speech language (Auto/Manual),
/// target translation language, and subtitle output layout.
class LanguageSettingsScreen extends ConsumerWidget {
  const LanguageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenLanguagesTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionLabel(l10n.languagesUiLabel),
          MatnbebinCard(
            child: SegmentedButton<AppLanguage>(
              segments: [
                ButtonSegment(
                  value: AppLanguage.system,
                  label: Text(l10n.themeAuto),
                ),
                const ButtonSegment(
                  value: AppLanguage.en,
                  label: Text('English'),
                ),
                const ButtonSegment(
                  value: AppLanguage.fa,
                  label: Text('فارسی'),
                ),
              ],
              selected: {settings.uiLanguage},
              onSelectionChanged: (sel) => notifier.updateSettings(
                (s) => s.copyWith(uiLanguage: sel.first),
              ),
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.languagesOutputModeLabel),
          MatnbebinCard(
            child: SegmentedButton<SubtitleOutputMode>(
              segments: [
                ButtonSegment(
                  value: SubtitleOutputMode.original,
                  label: Text(l10n.outputOriginal),
                ),
                ButtonSegment(
                  value: SubtitleOutputMode.translated,
                  label: Text(l10n.outputTranslated),
                ),
                ButtonSegment(
                  value: SubtitleOutputMode.bilingual,
                  label: Text(l10n.outputBilingual),
                ),
              ],
              selected: {settings.outputMode},
              onSelectionChanged: (sel) => notifier.updateSettings(
                (s) => s.copyWith(outputMode: sel.first),
              ),
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.languagesSourceLabel),
          MatnbebinCard(
            child: DropdownButtonFormField<String>(
              initialValue: settings.speechSourceLanguage,
              decoration: const InputDecoration(border: InputBorder.none),
              items: [
                DropdownMenuItem(
                  value: 'auto',
                  child: Text(l10n.langAutoDetect),
                ),
                ...SupportedLanguages.all.map(
                  (lang) => DropdownMenuItem(
                    value: lang.code,
                    child: Text('${lang.nativeName} (${lang.englishName})'),
                  ),
                ),
              ],
              onChanged: (code) {
                if (code != null) {
                  notifier.updateSettings(
                    (s) => s.copyWith(speechSourceLanguage: code),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.languagesTargetLabel),
          MatnbebinCard(
            child: RadioGroup<String>(
              groupValue: settings.targetLanguageCode,
              onChanged: (v) {
                if (v != null) {
                  notifier.updateSettings(
                    (s) => s.copyWith(targetLanguageCode: v),
                  );
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...SupportedLanguages.all.map(
                    (lang) => RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: MatnbebinColors.orangeAccent,
                      title: Text('${lang.nativeName} (${lang.englishName})'),
                      value: lang.code,
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.languagesMoreSoon,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
