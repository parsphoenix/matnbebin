import 'dart:collection';
import 'dart:developer' as dev;

/// Severity levels for [SecureLogger].
enum LogLevel { info, warning, error }

/// A single redacted log entry kept in a bounded ring buffer.
class SecureLogEntry {
  const SecureLogEntry({
    required this.timestamp,
    required this.level,
    required this.tag,
    required this.message,
  });

  final DateTime timestamp;
  final LogLevel level;
  final String tag;
  final String message;
}

/// Logger that automatically redacts API keys, Bearer tokens, and secrets.
class SecureLogger {
  SecureLogger({this.maxEntries = 120});

  final int maxEntries;
  final ListQueue<SecureLogEntry> _buffer = ListQueue<SecureLogEntry>();

  static final List<RegExp> _secretPatterns = [
    RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
    RegExp(r'\bsk-[A-Za-z0-9\-_]{10,}'),
    RegExp(r'\bAIza[0-9A-Za-z\-_]{15,}'),
    RegExp(r'\bToken\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
    RegExp(
      r'(api[_-]?key|x-goog-api-key|authorization)\s*[:=]\s*[^\s,;]+',
      caseSensitive: false,
    ),
  ];

  /// Redacts known secret patterns from [raw] text.
  static String redact(String raw) {
    var sanitized = raw;
    for (final pattern in _secretPatterns) {
      sanitized = sanitized.replaceAll(pattern, '[REDACTED]');
    }
    return sanitized;
  }

  /// Recent sanitized log entries for diagnostics.
  List<SecureLogEntry> get recentEntries => List.unmodifiable(_buffer);

  void info(String tag, String message) => _log(LogLevel.info, tag, message);

  void warning(String tag, String message) =>
      _log(LogLevel.warning, tag, message);

  void error(String tag, String message, [Object? err]) {
    final full = err == null ? message : '$message | $err';
    _log(LogLevel.error, tag, full);
  }

  void clear() => _buffer.clear();

  void _log(LogLevel level, String tag, String message) {
    final safeMsg = redact(message);
    final entry = SecureLogEntry(
      timestamp: DateTime.now(),
      level: level,
      tag: tag,
      message: safeMsg,
    );
    if (_buffer.length >= maxEntries) {
      _buffer.removeFirst();
    }
    _buffer.addLast(entry);
    dev.log(safeMsg, name: 'Matnbebin.$tag');
  }
}
