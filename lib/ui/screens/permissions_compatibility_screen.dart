import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Displays real device/OS compatibility flags, transparent platform limits,
/// and non-blocking permission controls.
class PermissionsCompatibilityScreen extends ConsumerStatefulWidget {
  const PermissionsCompatibilityScreen({super.key});

  @override
  ConsumerState<PermissionsCompatibilityScreen> createState() =>
      _PermissionsCompatibilityScreenState();
}

class _PermissionsCompatibilityScreenState
    extends ConsumerState<PermissionsCompatibilityScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(subtitleSessionProvider.notifier)
          .controller
          .refreshCapabilitiesAndPermissions(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(subtitleSessionProvider);
    final bridge = ref.read(platformBridgeProvider);
    final ctrl = ref.read(subtitleSessionProvider.notifier).controller;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;

    final caps = session.capabilities;
    final perms = session.permissions;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.screenCompatibilityTitle)),
      body: RefreshIndicator(
        onRefresh: ctrl.refreshCapabilitiesAndPermissions,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            MatnbebinCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    caps?.osVersionLabel ?? (isIos ? 'iOS' : 'Android'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    caps?.limitationSummary ??
                        (isIos
                            ? l10n.compatIosLimitationBody
                            : l10n.compatAndroidPlaybackDesc),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (isIos) ...[
              MatnbebinCard(
                borderColor: MatnbebinColors.statusProcessing,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.compatIosLimitationTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.compatIosLimitationBody,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            _PermRow(
              title: l10n.compatMic,
              ready: perms?.microphoneGranted ?? false,
              readyLabel: l10n.statusReady,
              actionLabel: l10n.actionGrantPermission,
              onPressed: () async {
                await bridge.requestMicrophonePermission();
                await ctrl.refreshCapabilitiesAndPermissions();
              },
            ),
            const SizedBox(height: 8),

            if (!isIos) ...[
              _PermRow(
                title: l10n.compatAndroidPlayback,
                subtitle: l10n.compatAndroidPlaybackDesc,
                ready: caps?.supportsSystemAudioCapture ?? false,
                readyLabel: l10n.statusReady,
                actionLabel: l10n.statusWarning,
                onPressed: null,
              ),
              const SizedBox(height: 8),
              _PermRow(
                title: l10n.compatOverlay,
                ready: perms?.overlayGranted ?? false,
                readyLabel: l10n.statusReady,
                actionLabel: l10n.actionGrantPermission,
                onPressed: () async {
                  await bridge.requestOverlayPermission();
                  await ctrl.refreshCapabilitiesAndPermissions();
                },
              ),
              const SizedBox(height: 8),
              _PermRow(
                title: l10n.compatNotifications,
                ready: perms?.notificationGranted ?? false,
                readyLabel: l10n.statusReady,
                actionLabel: l10n.actionGrantPermission,
                onPressed: () async {
                  await bridge.requestNotificationPermission();
                  await ctrl.refreshCapabilitiesAndPermissions();
                },
              ),
              const SizedBox(height: 8),
              _PermRow(
                title: l10n.compatAppSwitch,
                ready: perms?.usageStatsGranted ?? false,
                readyLabel: l10n.statusReady,
                actionLabel: l10n.actionOpenSettings,
                onPressed: () async {
                  await bridge.openUsageStatsSettings();
                },
              ),
              const SizedBox(height: 8),
              _PermRow(
                title: l10n.compatMediaSession,
                ready: perms?.notificationListenerGranted ?? false,
                readyLabel: l10n.statusReady,
                actionLabel: l10n.actionOpenSettings,
                onPressed: () async {
                  await bridge.openNotificationListenerSettings();
                },
              ),
            ] else ...[
              _PermRow(
                title: l10n.compatSpeech,
                ready: perms?.speechRecognitionGranted ?? false,
                readyLabel: l10n.statusReady,
                actionLabel: l10n.actionOpenSettings,
                onPressed: () => bridge.openAppSettings(),
              ),
              const SizedBox(height: 8),
              _PermRow(
                title: 'Picture-in-Picture & Live Activity',
                ready: (caps?.supportsPipSubtitles ?? false) ||
                    (caps?.supportsLiveActivity ?? false),
                readyLabel: l10n.statusReady,
                actionLabel: l10n.statusWarning,
                onPressed: null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  const _PermRow({
    required this.title,
    this.subtitle,
    required this.ready,
    required this.readyLabel,
    required this.actionLabel,
    required this.onPressed,
  });

  final String title;
  final String? subtitle;
  final bool ready;
  final String readyLabel;
  final String actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return MatnbebinCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (ready)
            StatusPill(label: readyLabel, tone: StatusTone.ready)
          else if (onPressed != null)
            OutlinedButton(onPressed: onPressed, child: Text(actionLabel))
          else
            StatusPill(label: actionLabel, tone: StatusTone.warning),
        ],
      ),
    );
  }
}
