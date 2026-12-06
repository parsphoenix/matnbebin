import '../../domain/entities/subtitle_models.dart';

/// Reconciles partial vs final speech chunks, removes duplicate overlap, and
/// shapes readable 2- or 3-line subtitle text without flickering.
class SubtitleStabilizer {
  SubtitleStabilizer({this.maxContextHistory = 4});

  final int maxContextHistory;
  final List<String> _recentFinalSegments = [];

  String _lastAcceptedOriginal = '';
  String _lastEmittedDisplayKey = '';
  final StringBuffer _rollingBuffer = StringBuffer();
  DateTime _lastRollingUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  /// Recent finalized sentences used as contextual memory for translation.
  List<String> get recentContext => List.unmodifiable(_recentFinalSegments);

  /// Clears stabilizer memory when starting a fresh session.
  void reset() {
    _recentFinalSegments.clear();
    _lastAcceptedOriginal = '';
    _lastEmittedDisplayKey = '';
    _rollingBuffer.clear();
    _lastRollingUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// Accumulates recognized speech into a readable 2- or 3-line subtitle buffer
  /// rather than discarding earlier words after every short audio chunk.
  String? accumulateRolling(
    String rawText, {
    required bool isFinal,
    required int maxLines,
    bool resyncedJump = false,
  }) {
    final cleaned = _normalizeWhitespace(rawText);
    if (cleaned.isEmpty) return null;

    final now = DateTime.now();
    final pauseReset = _lastRollingUpdate.millisecondsSinceEpoch > 0 &&
        now.difference(_lastRollingUpdate).inMilliseconds >= 3400;

    if (pauseReset && _rollingBuffer.length >= 16) {
      _rollingBuffer.clear();
      _lastAcceptedOriginal = '';
    }

    if (resyncedJump && _rollingBuffer.isNotEmpty) {
      final current = _normalizeWhitespace(_rollingBuffer.toString());
      _rollingBuffer
        ..clear()
        ..write(current.endsWith('…') ? '$current $cleaned' : '$current … $cleaned');
    } else {
      final existing = _normalizeWhitespace(_rollingBuffer.toString());
      if (existing.isEmpty) {
        _rollingBuffer.write(cleaned);
      } else {
        final lowerExisting = existing.toLowerCase();
        final lowerCleaned = cleaned.toLowerCase();
        if (lowerCleaned.startsWith(
          lowerExisting.substring(0, existing.length < 18 ? existing.length : 18),
        )) {
          _rollingBuffer
            ..clear()
            ..write(cleaned);
        } else {
          final delta = _trimWordOverlap(existing, cleaned, minOverlap: 1);
          if (delta.isEmpty) return null;
          _rollingBuffer
            ..clear()
            ..write('$existing $delta');
        }
      }
    }

    if (_rollingBuffer.length > 420) {
      final full = _rollingBuffer.toString();
      _rollingBuffer
        ..clear()
        ..write(full.substring(full.length - 300));
    }

    if (isFinal) {
      _lastAcceptedOriginal = cleaned;
      _recentFinalSegments.add(cleaned);
      while (_recentFinalSegments.length > maxContextHistory) {
        _recentFinalSegments.removeAt(0);
      }
    }
    _lastRollingUpdate = now;
    return clampForLines(_rollingBuffer.toString(), maxLines: maxLines);
  }

  /// Strips leading overlapping words repeated from the previous chunk and
  /// returns null if the new text is an exact or near duplicate.
  String? deduplicateSegment(String rawText, {required bool isFinal}) {
    final cleaned = _normalizeWhitespace(rawText);
    if (cleaned.isEmpty) return null;

    if (cleaned.toLowerCase() == _lastAcceptedOriginal.toLowerCase()) {
      return null;
    }

    var trimmed = cleaned;
    if (_lastAcceptedOriginal.isNotEmpty) {
      trimmed = _trimWordOverlap(_lastAcceptedOriginal, cleaned);
    }
    if (trimmed.isEmpty) return null;

    if (isFinal) {
      _lastAcceptedOriginal = cleaned;
      _recentFinalSegments.add(cleaned);
      while (_recentFinalSegments.length > maxContextHistory) {
        _recentFinalSegments.removeAt(0);
      }
    }
    return trimmed;
  }

  /// Returns true if a [SubtitleCue] carries genuinely new text worth updating UI.
  bool shouldEmitCue(SubtitleCue cue) {
    final key =
        '${cue.originalText.trim()}|${cue.translatedText.trim()}|${cue.isFinal}|${cue.isPaused}';
    if (key == _lastEmittedDisplayKey) {
      return false;
    }
    _lastEmittedDisplayKey = key;
    return true;
  }

  /// Formats text cleanly to respect [maxLines] (2 or 3) without cutting words awkwardly.
  static String clampForLines(String text, {required int maxLines}) {
    final normalized = _normalizeWhitespace(text);
    if (normalized.isEmpty) return '';
    final maxChars = maxLines >= 3 ? 132 : 88;
    if (normalized.length <= maxChars) return normalized;

    final tail = normalized.substring(normalized.length - maxChars);
    final firstSpace = tail.indexOf(' ');
    if (firstSpace > 0 && firstSpace < 18) {
      return '...${tail.substring(firstSpace + 1)}';
    }
    return '...$tail';
  }

  static String _normalizeWhitespace(String input) {
    return input.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _trimWordOverlap(
    String previous,
    String current, {
    int minOverlap = 2,
  }) {
    final prevWords = previous.split(' ').where((w) => w.isNotEmpty).toList();
    final currWords = current.split(' ').where((w) => w.isNotEmpty).toList();
    if (prevWords.isEmpty || currWords.isEmpty) return current;
    final maxOverlap =
        prevWords.length < currWords.length ? prevWords.length : currWords.length;

    for (var overlap = maxOverlap; overlap >= minOverlap; overlap--) {
      if (overlap == 1 && prevWords.last.length < 2) continue;
      final prevSuffix = prevWords
          .sublist(prevWords.length - overlap)
          .map((w) => w.toLowerCase())
          .join(' ');
      final currPrefix = currWords
          .sublist(0, overlap)
          .map((w) => w.toLowerCase())
          .join(' ');
      if (prevSuffix == currPrefix) {
        return currWords.sublist(overlap).join(' ').trim();
      }
    }
    return current;
  }
}
