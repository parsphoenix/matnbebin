import 'package:flutter/material.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/subtitle_models.dart';
import '../theme/matnbebin_theme.dart';

/// Brand mark for Matnbebin displaying the official app icon asset.
class MatnbebinLogo extends StatelessWidget {
  const MatnbebinLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        'assets/images/matnbebin_logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF0052FF),
            borderRadius: BorderRadius.circular(size * 0.22),
          ),
          child: Icon(
            Icons.subtitles_outlined,
            color: Colors.white,
            size: size * 0.58,
          ),
        ),
      ),
    );
  }
}

/// Consistent bordered container with 4px corner radius and no drop shadow.
class MatnbebinCard extends StatelessWidget {
  const MatnbebinCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBorder = borderColor ?? theme.colorScheme.outline;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MatnbebinTheme.cardRadius),
      side: BorderSide(color: effectiveBorder, width: 1),
    );

    return Material(
      color: theme.colorScheme.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Semantic status tone matching Matnbebin's Ready / Processing / Error scheme.
enum StatusTone { ready, processing, warning, error, neutral }

/// Compact status chip using Green, Orange, or Red indicator dot.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
  });

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (tone) {
      StatusTone.ready => MatnbebinColors.statusReady,
      StatusTone.processing || StatusTone.warning => MatnbebinColors.statusProcessing,
      StatusTone.error => MatnbebinColors.statusError,
      StatusTone.neutral => theme.textTheme.bodySmall?.color ?? Colors.grey,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(MatnbebinTheme.controlRadius),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimal uppercase/muted section header.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
      ),
    );
  }
}

/// Live subtitle card honoring font size, line limits, colors, opacity, and mixed RTL/LTR.
class SubtitlePreviewBox extends StatelessWidget {
  const SubtitlePreviewBox({
    super.key,
    required this.style,
    required this.outputMode,
    required this.originalText,
    required this.translatedText,
    required this.sourceLanguageCode,
    required this.targetLanguageCode,
  });

  final SubtitleStyleConfig style;
  final SubtitleOutputMode outputMode;
  final String originalText;
  final String translatedText;
  final String sourceLanguageCode;
  final String targetLanguageCode;

  @override
  Widget build(BuildContext context) {
    final bgColor = Color(style.backgroundColorArgb)
        .withValues(alpha: style.backgroundOpacity.clamp(0.15, 1.0));

    final isSourceRtl = SupportedLanguages.byCode(sourceLanguageCode).isRtl;
    final isTargetRtl = SupportedLanguages.byCode(targetLanguageCode).isRtl;

    return FractionallySizedBox(
      widthFactor: style.widthFraction.clamp(0.45, 1.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(MatnbebinTheme.cardRadius),
          border: Border.all(
            color: MatnbebinColors.orangeAccent.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (outputMode == SubtitleOutputMode.bilingual &&
                originalText.trim().isNotEmpty) ...[
              Directionality(
                textDirection: isSourceRtl ? TextDirection.rtl : TextDirection.ltr,
                child: Text(
                  originalText,
                  maxLines: style.maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(style.originalTextColorArgb),
                    fontSize: (style.fontSize - 2).clamp(11.0, 26.0),
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 5),
            ],
            if (outputMode == SubtitleOutputMode.original)
              Directionality(
                textDirection: isSourceRtl ? TextDirection.rtl : TextDirection.ltr,
                child: Text(
                  originalText,
                  maxLines: style.maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(style.textColorArgb),
                    fontSize: style.fontSize,
                    fontWeight: FontWeight.w500,
                    height: 1.38,
                  ),
                ),
              )
            else
              Directionality(
                textDirection: isTargetRtl ? TextDirection.rtl : TextDirection.ltr,
                child: Text(
                  translatedText,
                  maxLines: style.maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(style.translatedTextColorArgb),
                    fontSize: style.fontSize,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
