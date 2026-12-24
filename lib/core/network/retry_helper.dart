import 'dart:async';
import 'dart:math';

import 'package:t2mna/core/network/network_error_classifier.dart';

abstract final class RetryHelper {
  static final Random _random = Random();

  static Future<T> run<T>(
    Future<T> Function() action, {
    int maxAttempts = 3,
    Duration initialDelay = const Duration(milliseconds: 300),
    bool Function(Object error)? shouldRetry,
  }) async {
    assert(maxAttempts >= 1);
    var attempt = 0;
    while (true) {
      attempt++;
      try {
        return await action();
      } catch (error) {
        final retryable =
            shouldRetry?.call(error) ??
            NetworkErrorClassifier.classify(error).isRetryable;
        if (!retryable || attempt >= maxAttempts) {
          rethrow;
        }
        final backoffMs = initialDelay.inMilliseconds * (1 << (attempt - 1));
        final jitterMs = _random.nextInt(100);
        await Future<void>.delayed(
          Duration(milliseconds: backoffMs + jitterMs),
        );
      }
    }
  }
}
