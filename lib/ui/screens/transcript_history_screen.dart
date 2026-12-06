import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/matnbebin_widgets.dart';

/// Displays optionally saved transcript entries with search, copy, and deletion.
class TranscriptHistoryScreen extends ConsumerStatefulWidget {
  const TranscriptHistoryScreen({super.key});

  @override
  ConsumerState<TranscriptHistoryScreen> createState() =>
      _TranscriptHistoryScreenState();
}

class _TranscriptHistoryScreenState
    extends ConsumerState<TranscriptHistoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(transcriptHistoryProvider(_query));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.screenHistoryTitle),
        actions: [
          IconButton(
            tooltip: l10n.actionClearAll,
            onPressed: () async {
              await ref.read(transcriptRepositoryProvider).clearAll();
              ref.invalidate(transcriptHistoryProvider);
            },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.historySearchHint,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (entries) {
                if (entries.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.historyEmpty,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final item = entries[idx];
                    final isSrcRtl =
                        SupportedLanguages.byCode(item.sourceLanguageCode)
                            .isRtl;
                    final isTgtRtl =
                        SupportedLanguages.byCode(item.targetLanguageCode)
                            .isRtl;

                    return MatnbebinCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${item.sourceLanguageCode.toUpperCase()} → ${item.targetLanguageCode.toUpperCase()}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    iconSize: 18,
                                    tooltip: l10n.actionCopy,
                                    onPressed: () {
                                      final joined = [
                                        if (item.originalText.isNotEmpty)
                                          item.originalText,
                                        if (item.translatedText.isNotEmpty)
                                          item.translatedText,
                                      ].join('\n');
                                      Clipboard.setData(
                                        ClipboardData(text: joined),
                                      );
                                    },
                                    icon: const Icon(Icons.copy_outlined),
                                  ),
                                  IconButton(
                                    iconSize: 18,
                                    tooltip: l10n.actionDelete,
                                    onPressed: item.id == null
                                        ? null
                                        : () async {
                                            await ref
                                                .read(
                                                  transcriptRepositoryProvider,
                                                )
                                                .deleteById(item.id!);
                                            ref.invalidate(
                                              transcriptHistoryProvider,
                                            );
                                          },
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (item.originalText.isNotEmpty) ...[
                            Directionality(
                              textDirection:
                                  isSrcRtl ? TextDirection.rtl : TextDirection.ltr,
                              child: Text(
                                item.originalText,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          if (item.translatedText.isNotEmpty)
                            Directionality(
                              textDirection:
                                  isTgtRtl ? TextDirection.rtl : TextDirection.ltr,
                              child: Text(
                                item.translatedText,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
