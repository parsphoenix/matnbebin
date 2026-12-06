import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// General Settings hub linking specialized settings screens and controlling
/// Theme, Activation Mode, Battery Saver, Cellular Warnings, and Reset.
class GeneralSettingsScreen extends ConsumerWidget {
  const GeneralSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionLabel(l10n.settingsTheme),
          MatnbebinCard(
            child: SegmentedButton<AppThemePreference>(
              segments: [
                ButtonSegment(
                  value: AppThemePreference.dark,
                  label: Text(l10n.themeDark),
                ),
                ButtonSegment(
                  value: AppThemePreference.light,
                  label: Text(l10n.themeLight),
                ),
                ButtonSegment(
                  value: AppThemePreference.auto,
                  label: Text(l10n.themeAuto),
                ),
              ],
              selected: {settings.themePreference},
              onSelectionChanged: (sel) => notifier.updateSettings(
                (s) => s.copyWith(themePreference: sel.first),
              ),
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.settingsActivationMode),
          MatnbebinCard(
            child: DropdownButtonFormField<ActivationMode>(
              initialValue: settings.activationMode,
              decoration: const InputDecoration(border: InputBorder.none),
              items: [
                DropdownMenuItem(
                  value: ActivationMode.autoSupportedApps,
                  child: Text(l10n.activationAuto),
                ),
                DropdownMenuItem(
                  value: ActivationMode.manual,
                  child: Text(l10n.activationManual),
                ),
                DropdownMenuItem(
                  value: ActivationMode.completelyOff,
                  child: Text(l10n.activationOff),
                ),
              ],
              onChanged: (v) async {
                if (v != null) {
                  await notifier.updateSettings(
                    (s) => s.copyWith(activationMode: v),
                  );
                  await ref
                      .read(subtitleSessionProvider.notifier)
                      .controller
                      .syncActivationMode(v);
                }
              },
            ),
          ),
          const SizedBox(height: 12),

          MatnbebinCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.settingsBatterySaver),
                  subtitle: Text(
                    l10n.settingsBatterySaverDesc,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: settings.batterySaver,
                  onChanged: (v) => notifier.updateSettings(
                    (s) => s.copyWith(batterySaver: v),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.settingsCellularWarning),
                  subtitle: Text(
                    l10n.settingsCellularWarningDesc,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: settings.warnOnCellular,
                  onChanged: (v) => notifier.updateSettings(
                    (s) => s.copyWith(warnOnCellular: v),
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.settingsNonEssentialNotifs),
                  subtitle: Text(
                    l10n.settingsNonEssentialNotifsDesc,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  value: settings.nonEssentialNotifications,
                  onChanged: (v) => notifier.updateSettings(
                    (s) => s.copyWith(nonEssentialNotifications: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          SectionLabel(l10n.settingsLinksSection),
          MatnbebinCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _NavTile(
                  icon: Icons.text_fields,
                  title: l10n.screenAppearanceTitle,
                  onTap: () => context.push(MatnbebinRouter.appearance),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.language,
                  title: l10n.screenLanguagesTitle,
                  onTap: () => context.push(MatnbebinRouter.languages),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.auto_awesome,
                  title: l10n.screenAiSettingsTitle,
                  onTap: () => context.push(MatnbebinRouter.aiSettings),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.hub_outlined,
                  title: l10n.screenProvidersTitle,
                  onTap: () => context.push(MatnbebinRouter.providers),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.verified_user_outlined,
                  title: l10n.screenCompatibilityTitle,
                  onTap: () => context.push(MatnbebinRouter.compatibility),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.monitor_heart_outlined,
                  title: l10n.screenStatusTitle,
                  onTap: () => context.push(MatnbebinRouter.status),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.shield_outlined,
                  title: l10n.screenPrivacyTitle,
                  onTap: () => context.push(MatnbebinRouter.privacy),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.history,
                  title: l10n.screenHistoryTitle,
                  onTap: () => context.push(MatnbebinRouter.history),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.error_outline,
                  title: l10n.screenErrorsTitle,
                  onTap: () => context.push(MatnbebinRouter.errors),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.help_outline,
                  title: l10n.screenHelpTitle,
                  onTap: () => context.push(MatnbebinRouter.help),
                ),
                const Divider(),
                _NavTile(
                  icon: Icons.info_outline,
                  title: l10n.screenAboutTitle,
                  onTap: () => context.push(MatnbebinRouter.about),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          OutlinedButton(
            onPressed: () async {
              await notifier.resetToDefaults();
              await ref
                  .read(subtitleSessionProvider.notifier)
                  .controller
                  .syncActivationMode(AppSettings.defaults().activationMode);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.actionResetDefaults)),
                );
              }
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: MatnbebinColors.statusError,
            ),
            child: Text(l10n.actionResetDefaults),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, size: 20, color: MatnbebinColors.orangeAccent),
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: onTap,
    );
  }
}
