import 'package:firebase_auth/firebase_auth.dart';
import 'error_keys.dart';
import 'failures.dart';

abstract final class FirebaseErrorMapper {
  static Failure mapAuthException(FirebaseAuthException e) {
    final key = switch (e.code) {
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        ErrorKeys.invalidCredentials,
      'email-already-in-use' => ErrorKeys.emailAlreadyInUse,
      'weak-password' => ErrorKeys.weakPassword,
      'invalid-email' => ErrorKeys.invalidEmail,
      'network-request-failed' => ErrorKeys.networkError,
      _ => ErrorKeys.unexpectedError,
    };
    return ServerFailure(key);
  }

  static Failure mapFirebaseException(FirebaseException e) {
    if (e.code == 'unavailable') {
      return const ServerFailure(ErrorKeys.networkError);
    }
    return const ServerFailure(ErrorKeys.serverError);
  }
}