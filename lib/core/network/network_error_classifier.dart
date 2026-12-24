import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/core/Errors/error_keys.dart';
import 'package:t2mna/core/Errors/failures.dart';
import 'package:t2mna/core/Errors/firebase_error_mapper.dart';

enum NetworkErrorKind {
  offline,
  timeout,
  serverUnavailable,
  permissionDenied,
  unauthenticated,
  invalidData,
  unknown,
}

class ClassifiedNetworkError {
  const ClassifiedNetworkError({
    required this.kind,
    required this.failure,
    required this.isRetryable,
  });

  final NetworkErrorKind kind;
  final Failure failure;
  final bool isRetryable;
}

abstract final class NetworkErrorClassifier {
  static ClassifiedNetworkError classify(Object error) {
    if (error is TimeoutException) {
      return const ClassifiedNetworkError(
        kind: NetworkErrorKind.timeout,
        failure: ServerFailure(ErrorKeys.timeoutError),
        isRetryable: true,
      );
    }
    if (error is SocketException) {
      return const ClassifiedNetworkError(
        kind: NetworkErrorKind.offline,
        failure: ServerFailure(ErrorKeys.networkError),
        isRetryable: true,
      );
    }
    if (error is FirebaseAuthException) {
      final failure = FirebaseErrorMapper.mapAuthException(error);
      final isNetwork = error.code == 'network-request-failed';
      return ClassifiedNetworkError(
        kind: isNetwork
            ? NetworkErrorKind.offline
            : NetworkErrorKind.unauthenticated,
        failure: failure,
        isRetryable: isNetwork,
      );
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'unavailable' ||
        'network-request-failed' => const ClassifiedNetworkError(
          kind: NetworkErrorKind.serverUnavailable,
          failure: ServerFailure(ErrorKeys.networkError),
          isRetryable: true,
        ),
        'deadline-exceeded' => const ClassifiedNetworkError(
          kind: NetworkErrorKind.timeout,
          failure: ServerFailure(ErrorKeys.timeoutError),
          isRetryable: true,
        ),
        'permission-denied' => const ClassifiedNetworkError(
          kind: NetworkErrorKind.permissionDenied,
          failure: ServerFailure(ErrorKeys.permissionDenied),
          isRetryable: false,
        ),
        'unauthenticated' => const ClassifiedNetworkError(
          kind: NetworkErrorKind.unauthenticated,
          failure: ServerFailure(ErrorKeys.unauthenticated),
          isRetryable: false,
        ),
        'invalid-argument' ||
        'failed-precondition' => const ClassifiedNetworkError(
          kind: NetworkErrorKind.invalidData,
          failure: ServerFailure(ErrorKeys.invalidData),
          isRetryable: false,
        ),
        _ => const ClassifiedNetworkError(
          kind: NetworkErrorKind.unknown,
          failure: ServerFailure(ErrorKeys.serverError),
          isRetryable: false,
        ),
      };
    }
    return const ClassifiedNetworkError(
      kind: NetworkErrorKind.unknown,
      failure: ServerFailure(ErrorKeys.unexpectedError),
      isRetryable: false,
    );
  }
}
