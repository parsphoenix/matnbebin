import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Subtitle appearance editor with live draggable preview, colors, width,
/// lines (2/3), positioning, safe margins, lock toggle, and Reset to Defaults.
class SubtitleAppearanceScreen extends ConsumerWidget {
  const SubtitleAppearanceScreen({super.key});

  static const List<int> _textPalette = [
    0xFFFFFFFF,
    0xFFFFD580,
    0xFFB8C2D1,
    0xFF7DD3FC,
    0xFFFF8C38,
  ];

  static const List<int> _bgPalette = [
    0xFF0E1117,
    0xFF000000,
    0xFF1E293B,
    0xFF231712,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? AppSettings.defaults();
    final style = settings.subtitleStyle;
    final notifier = ref.read(appSettingsProvider.notifier);
    final sessionCtrl = ref.read(subtitleSessionProvider.notifier).controller;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;

    Future<void> updateStyle(SubtitleStyleConfig next) async {
      await notifier.updateSettings((s) => s.copyWith(subtitleStyle: next));
      await sessionCtrl.syncStyleToOverlay(next);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.screenAppearanceTitle),
        actions: [
          TextButton(
            onPressed: () => updateStyle(SubtitleStyleConfig.defaults()),
            child: Text(l10n.actionResetDefaults),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isIos) ...[
            MatnbebinCard(
              borderColor: MatnbebinColors.statusProcessing,
              child: Text(
                l10n.appearanceIosNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
          ],

          SectionLabel(l10n.appearanceLivePreview),
          Container(
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFF090B0F),
              borderRadius: BorderRadius.circular(MatnbebinTheme.cardRadius),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            padding: EdgeInsets.all(style.safeMarginDp.clamp(4.0, 28.0)),
            child: Align(
              alignment: _alignmentFor(style),
              child: SubtitlePreviewBox(
                style: style,
                outputMode: settings.outputMode,
                originalText: l10n.appearancePreviewOriginal,
                translatedText: l10n.appearancePreviewTranslated,
                sourceLanguageCode: 'en',
                targetLanguageCode: settings.targetLanguageCode,
              ),
            ),
          ),
          const SizedBox(height: 16),

          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SliderRow(
                  label: l10n.appearanceFontSize,
                  valueLabel: '${style.fontSize.round()} px',
                  value: style.fontSize,
                  min: 12,
                  max: 28,
                  onChanged: (v) => updateStyle(style.copyWith(fontSize: v)),
                ),
                _SliderRow(
                  label: l10n.appearanceWidth,
                  valueLabel: '${(style.widthFraction * 100).round()}%',
                  value: style.widthFraction,
                  min: 0.50,
                  max: 0.98,
                  onChanged: (v) =>
                      updateStyle(style.copyWith(widthFraction: v)),
                ),
                _SliderRow(
                  label: l10n.appearanceBgOpacity,
                  valueLabel: '${(style.backgroundOpacity * 100).round()}%',
                  value: style.backgroundOpacity,
                  min: 0.20,
                  max: 1.0,
                  onChanged: (v) =>
                      updateStyle(style.copyWith(backgroundOpacity: v)),
                ),
                _SliderRow(
                  label: l10n.appearanceSafeMargin,
                  valueLabel: '${style.safeMarginDp.round()} dp',
                  value: style.safeMarginDp,
                  min: 4,
                  max: 32,
                  onChanged: (v) =>
                      updateStyle(style.copyWith(safeMarginDp: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.appearanceLines,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 2, label: Text(l10n.appearanceTwoLines)),
                    ButtonSegment(value: 3, label: Text(l10n.appearanceThreeLines)),
                  ],
                  selected: {style.maxLines},
                  onSelectionChanged: (s) =>
                      updateStyle(style.copyWith(maxLines: s.first)),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.appearancePosition,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _posChip(l10n.posTop, SubtitlePosition.top, style, updateStyle),
                    _posChip(l10n.posMiddle, SubtitlePosition.middle, style, updateStyle),
                    _posChip(l10n.posBottom, SubtitlePosition.bottom, style, updateStyle),
                    _posChip(l10n.posCustom, SubtitlePosition.custom, style, updateStyle),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.appearanceLockPosition),
                  value: style.positionLocked,
                  onChanged: (v) =>
                      updateStyle(style.copyWith(positionLocked: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          MatnbebinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ColorPickerRow(
                  label: l10n.appearanceTextColor,
                  palette: _textPalette,
                  selectedArgb: style.textColorArgb,
                  onSelect: (c) => updateStyle(style.copyWith(textColorArgb: c)),
                ),
                const SizedBox(height: 12),
                _ColorPickerRow(
                  label: l10n.appearanceOriginalColor,
                  palette: _textPalette,
                  selectedArgb: style.originalTextColorArgb,
                  onSelect: (c) =>
                      updateStyle(style.copyWith(originalTextColorArgb: c)),
                ),
                const SizedBox(height: 12),
                _ColorPickerRow(
                  label: l10n.appearanceTranslatedColor,
                  palette: _textPalette,
                  selectedArgb: style.translatedTextColorArgb,
                  onSelect: (c) =>
                      updateStyle(style.copyWith(translatedTextColorArgb: c)),
                ),
                const SizedBox(height: 12),
                _ColorPickerRow(
                  label: l10n.appearanceBgColor,
                  palette: _bgPalette,
                  selectedArgb: style.backgroundColorArgb,
                  onSelect: (c) =>
                      updateStyle(style.copyWith(backgroundColorArgb: c)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Alignment _alignmentFor(SubtitleStyleConfig style) {
    return switch (style.position) {
      SubtitlePosition.top => Alignment.topCenter,
      SubtitlePosition.middle => Alignment.center,
      SubtitlePosition.bottom => Alignment.bottomCenter,
      SubtitlePosition.custom => Alignment(
          ((style.customNormalizedX - 0.5) * 2).clamp(-0.9, 0.9),
          ((style.customNormalizedY - 0.5) * 2).clamp(-0.9, 0.9),
        ),
    };
  }

  Widget _posChip(
    String label,
    SubtitlePosition pos,
    SubtitleStyleConfig style,
    Future<void> Function(SubtitleStyleConfig) updateStyle,
  ) {
    final selected = style.position == pos;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => updateStyle(style.copyWith(position: pos)),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              valueLabel,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: MatnbebinColors.orangeAccent,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          activeColor: MatnbebinColors.orangeAccent,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _ColorPickerRow extends StatelessWidget {
  const _ColorPickerRow({
    required this.label,
    required this.palette,
    required this.selectedArgb,
    required this.onSelect,
  });

  final String label;
  final List<int> palette;
  final int selectedArgb;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        Row(
          children: palette.map((argb) {
            final isSelected = argb == selectedArgb;
            return GestureDetector(
              onTap: () => onSelect(argb),
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsetsDirectional.only(end: 10),
                decoration: BoxDecoration(
                  color: Color(argb),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: isSelected
                        ? MatnbebinColors.orangeAccent
                        : Theme.of(context).colorScheme.outline,
                    width: isSelected ? 2.5 : 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
