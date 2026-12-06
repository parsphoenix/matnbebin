import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';

import '../../domain/services/ai_contracts.dart';

/// Combines ASR language metadata, Google ML Kit on-device Language ID, and
/// script heuristics to detect spoken language accurately with confidence gates.
class HybridLanguageDetector implements LanguageDetector {
  HybridLanguageDetector({
    LanguageIdentifier? mlKitIdentifier,
    this.confidenceThreshold = 0.65,
  }) : _mlKit = mlKitIdentifier;

  final LanguageIdentifier? _mlKit;
  final double confidenceThreshold;

  @override
  Future<LanguageDetectionOutcome> detectLanguage(
    String text, {
    String? asrLanguageHint,
    double? asrConfidence,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) {
      return LanguageDetectionOutcome(
        languageCode: asrLanguageHint ?? 'en',
        confidence: asrConfidence ?? 0.0,
        needsUserConfirmation: true,
      );
    }

    // 1. Check ML Kit if available on mobile runtime; gracefully fallback on tests/desktop.
    if (_mlKit != null) {
      try {
        final candidates = await _mlKit.identifyPossibleLanguages(clean);
        if (candidates.isNotEmpty) {
          final top = candidates.first;
          if (top.languageTag != 'und' && top.confidence >= 0.45) {
            final normalized = top.languageTag.split('-').first.toLowerCase();
            final combinedConf = asrConfidence != null
                ? (top.confidence * 0.6 + asrConfidence * 0.4)
                : top.confidence;
            return LanguageDetectionOutcome(
              languageCode: normalized,
              confidence: combinedConf,
              needsUserConfirmation: combinedConf < confidenceThreshold,
            );
          }
        }
      } catch (_) {
        // Fallback to ASR hint + Unicode script heuristics.
      }
    }

    // 2. Trust confident ASR metadata when present.
    if (asrLanguageHint != null &&
        asrLanguageHint.isNotEmpty &&
        asrLanguageHint != 'auto' &&
        (asrConfidence ?? 0.78) >= confidenceThreshold) {
      return LanguageDetectionOutcome(
        languageCode: asrLanguageHint.split(RegExp('[-_]')).first.toLowerCase(),
        confidence: asrConfidence ?? 0.80,
        needsUserConfirmation: false,
      );
    }

    // 3. Deterministic Unicode script fallback (reliable for FA/AR/RU/JA/KO/ZH/EN).
    final scriptGuess = _guessByScript(clean);
    final conf = asrConfidence ?? (clean.length >= 16 ? 0.72 : 0.52);
    return LanguageDetectionOutcome(
      languageCode: scriptGuess,
      confidence: conf,
      needsUserConfirmation: conf < confidenceThreshold,
    );
  }

  static String _guessByScript(String text) {
    if (RegExp(r'[\u06AF\u0686\u067E\u0698\u06CC\u06A9]').hasMatch(text)) {
      return 'fa';
    }
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
      return 'ar';
    }
    if (RegExp(r'[\u0400-\u04FF]').hasMatch(text)) {
      return 'ru';
    }
    if (RegExp(r'[\u3040-\u30FF]').hasMatch(text)) {
      return 'ja';
    }
    if (RegExp(r'[\uAC00-\uD7AF]').hasMatch(text)) {
      return 'ko';
    }
    if (RegExp(r'[\u4E00-\u9FFF]').hasMatch(text)) {
      return 'zh';
    }
    if (RegExp(r'[a-zA-Z]').hasMatch(text)) {
      return 'en';
    }
    return 'en';
  }
}
