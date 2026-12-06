import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/entities/enums.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Displays categorized error alerts with plain user language and Retry / Stop recovery.
class ErrorRecoveryScreen extends ConsumerWidget {
  const ErrorRecoveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(subtitleSessionProvider);
    final ctrl = ref.read(subtitleSessionProvider.notifier).controller;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.screenErrorsTitle),
        actions: [
          if (session.errors.isNotEmpty)
            TextButton(
              onPressed: ctrl.clearErrors,
              child: Text(l10n.actionClearAll),
            ),
        ],
      ),
      body: session.errors.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 40,
                      color: MatnbebinColors.statusReady,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.errorsEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: session.errors.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final err = session.errors[idx];
                final isWarning =
                    err.category == MatnbebinErrorCategory.thermalThrottle ||
                        err.category == MatnbebinErrorCategory.cellularSwitch ||
                        err.category ==
                            MatnbebinErrorCategory.lowLanguageConfidence;
                return MatnbebinCard(
                  borderColor: isWarning
                      ? MatnbebinColors.statusProcessing
                      : MatnbebinColors.statusError,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              err.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          StatusPill(
                            label: isWarning
                                ? l10n.statusWarning
                                : l10n.statusError,
                            tone: isWarning
                                ? StatusTone.warning
                                : StatusTone.error,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        err.message,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        err.suggestedAction,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: MatnbebinColors.orangeAccent,
                            ),
                      ),
                      if (err.technicalDetail != null &&
                          err.technicalDetail!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          err.technicalDetail!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                              ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (err.isRecoverable)
                            ElevatedButton(
                              onPressed: () => ctrl.startSession(),
                              child: Text(l10n.actionRetry),
                            ),
                          OutlinedButton(
                            onPressed: () => ctrl.stopSession(),
                            child: Text(l10n.actionStop),
                          ),
                          if (err.category == MatnbebinErrorCategory.apiAuth)
                            TextButton(
                              onPressed: () =>
                                  context.push(MatnbebinRouter.providers),
                              child: Text(l10n.screenProvidersTitle),
                            ),
                          if (err.category ==
                              MatnbebinErrorCategory.permissionDenied)
                            TextButton(
                              onPressed: () =>
                                  context.push(MatnbebinRouter.compatibility),
                              child: Text(l10n.actionGrantPermission),
                            ),
                          if (err.category == MatnbebinErrorCategory.volumeMuted)
                            ElevatedButton(
                              onPressed: () async {
                                await ref
                                    .read(platformBridgeProvider)
                                    .setMinimumMediaVolume();
                                ctrl.clearErrors();
                              },
                              child: Text(l10n.actionSetMinVolume),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
