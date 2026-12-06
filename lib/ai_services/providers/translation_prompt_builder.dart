import '../../domain/entities/enums.dart';
import '../../domain/entities/subtitle_models.dart';
import '../../domain/services/ai_contracts.dart';

/// Builds consistent, context-preserving prompts for LLM translation adapters.
class TranslationPromptBuilder {
  TranslationPromptBuilder._();

  /// Returns system instructions honoring style, tone, idioms, and profanity rules.
  static String buildSystemPrompt(TranslationRequest request) {
    final target = SupportedLanguages.byCode(request.targetLanguageCode);
    final sourceLabel = request.sourceLanguageCode == 'auto'
        ? 'auto-detected language'
        : SupportedLanguages.byCode(request.sourceLanguageCode).englishName;

    final styleDirective = switch (request.style) {
      TranslationStyle.smartNatural =>
        'Smart Natural Translation: convey meaning naturally in the target language, preserve idioms culturally rather than literally, match speaker tone and sentence flow, and keep technical/domain terms accurate.',
      TranslationStyle.natural =>
        'Natural conversational phrasing suitable for live video subtitles.',
      TranslationStyle.formal =>
        'Polite, clear, formal register while preserving exact meaning.',
      TranslationStyle.faithful =>
        'Stay close to source clause structure and wording without awkward literalism.',
      TranslationStyle.specialist =>
        'Preserve domain terminology, proper nouns, and technical terms precisely.',
    };

    final profanityDirective = request.censorProfanity
        ? 'Replace explicit profanity softly with clean equivalents.'
        : 'Do NOT censor or soften profanity or strong expressions; translate faithfully.';

    return '''
You are Matnbebin's live subtitle translation engine.
Translate from $sourceLabel to ${target.englishName} (${target.code}).
Style: $styleDirective
Censorship rule: $profanityDirective
Rules:
- Keep output concise and easy to read in 1 to 3 subtitle lines.
- Preserve speaker intent, tone, and punctuation.
- Return ONLY a JSON object with exact keys: "translated_text" (string) and "source_language" (ISO 639-1 two-letter code string).''';
  }

  /// Builds the user payload including recent context utterances for coherence.
  static String buildUserPrompt(TranslationRequest request) {
    final buffer = StringBuffer();
    if (request.recentContext.isNotEmpty) {
      buffer.writeln('Recent preceding subtitles for context (do not re-translate):');
      for (final line in request.recentContext) {
        buffer.writeln('- $line');
      }
      buffer.writeln();
    }
    buffer.write('Translate this utterance:\n${request.text}');
    return buffer.toString();
  }
}
