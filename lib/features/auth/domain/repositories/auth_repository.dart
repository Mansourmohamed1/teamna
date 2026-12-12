import 'package:dartz/dartz.dart';
import 'package:t2mna/core/Errors/failures.dart';
import 'package:t2mna/features/auth/domain/entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> register({
    required String fullName,
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> signInWithGoogle();

  Future<Either<Failure, Unit>> resetPassword({required String email});

  Future<Either<Failure, Unit>> logout();
  Future<Either<Failure, bool>> checkEmailVerified();

  Future<Either<Failure, Unit>> resendVerificationEmail();
}
