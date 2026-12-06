import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

import '../../domain/entities/enums.dart';
import '../../domain/services/ai_contracts.dart';
import '../logging/secure_logger.dart';

/// Builds configured [Dio] instances and handles transient retry with backoff,
/// tuned to stay reliable on high-ping, cellular, and VPN connections.
class DioClientFactory {
  DioClientFactory({required this.logger});

  final SecureLogger logger;

  /// Creates a [Dio] client with generous timeouts for high-ping/weak links.
  Dio create({
    Duration connectTimeout = const Duration(seconds: 20),
    Duration sendTimeout = const Duration(seconds: 45),
    Duration receiveTimeout = const Duration(seconds: 60),
  }) {
    final dio = Dio(
      BaseOptions(
        connectTimeout: connectTimeout,
        sendTimeout: sendTimeout,
        receiveTimeout: receiveTimeout,
        validateStatus: (code) => code != null && code < 600,
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (err, handler) {
          logger.warning(
            'HTTP',
            'Network error on ${err.requestOptions.uri.host}: ${err.type.name}',
          );
          handler.next(err);
        },
      ),
    );
    return dio;
  }

  /// Executes [operation] with exponential backoff on transient failures/timeouts.
  Future<T> executeWithBackoff<T>(
    Future<T> Function() operation, {
    int maxAttempts = 3,
    Duration initialDelay = const Duration(milliseconds: 400),
  }) async {
    var attempt = 0;
    final rng = Random();

    while (true) {
      attempt++;
      try {
        return await operation();
      } on AiProviderException catch (e) {
        final retryable = e.category == MatnbebinErrorCategory.apiRateLimit ||
            e.category == MatnbebinErrorCategory.offline ||
            (e.category == MatnbebinErrorCategory.providerError &&
                (e.statusCode == null || e.statusCode! >= 500));
        if (!retryable || attempt >= maxAttempts) {
          rethrow;
        }
        final baseMs = e.retryAfterSeconds != null
            ? e.retryAfterSeconds! * 1000
            : initialDelay.inMilliseconds * pow(2, attempt - 1).toInt();
        final jitterMs = rng.nextInt(250);
        await Future<void>.delayed(Duration(milliseconds: baseMs + jitterMs));
      } on DioException catch (e) {
        final retryable = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.unknown;
        if (!retryable || attempt >= maxAttempts) {
          throw mapDioException(e);
        }
        final delayMs =
            initialDelay.inMilliseconds * pow(2, attempt - 1).toInt() +
                rng.nextInt(250);
        await Future<void>.delayed(Duration(milliseconds: delayMs));
      }
    }
  }

  /// Converts a [DioException] into a categorized [AiProviderException].
  static AiProviderException mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return AiProviderException(
        category: MatnbebinErrorCategory.offline,
        message: 'Slow or unstable network (${e.type.name}).',
      );
    }
    return AiProviderException(
      category: MatnbebinErrorCategory.providerError,
      statusCode: e.response?.statusCode,
      message: 'Network request failed (${e.type.name}).',
    );
  }

  /// Maps HTTP error codes and extracts a concise redacted diagnostic snippet.
  static AiProviderException mapHttpStatus(int statusCode, dynamic body) {
    final extracted = _extractErrorMessage(body);
    final safeSnippet = SecureLogger.redact(extracted);
    if (statusCode == 401 || statusCode == 403) {
      return AiProviderException(
        category: MatnbebinErrorCategory.apiAuth,
        statusCode: statusCode,
        message: 'Authentication rejected ($statusCode): $safeSnippet',
      );
    }
    if (statusCode == 429) {
      return AiProviderException(
        category: MatnbebinErrorCategory.apiRateLimit,
        statusCode: statusCode,
        retryAfterSeconds: 2,
        message: 'Rate limit exceeded (429): $safeSnippet',
      );
    }
    return AiProviderException(
      category: MatnbebinErrorCategory.providerError,
      statusCode: statusCode,
      message: 'HTTP $statusCode: $safeSnippet',
    );
  }

  static String _extractErrorMessage(dynamic body) {
    if (body is Map<String, dynamic>) {
      final err = body['error'];
      if (err is Map<String, dynamic> && err['message'] is String) {
        return err['message'] as String;
      }
      if (body['message'] is String) {
        return body['message'] as String;
      }
    }
    final text = body?.toString() ?? '';
    return text.length > 180 ? text.substring(0, 180) : text;
  }
}
