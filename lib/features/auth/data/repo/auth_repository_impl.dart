import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/core/cache/cache_helper.dart';
import 'package:t2mna/core/Errors/error_keys.dart';
import 'package:t2mna/core/Errors/failures.dart';
import 'package:t2mna/core/Errors/firebase_error_mapper.dart';
import 'package:t2mna/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:t2mna/features/profile/data/datasources/profile_cv_service.dart';

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final CacheHelper _cacheHelper;

  AuthRepositoryImpl(this._remoteDataSource, this._cacheHelper);

  @override
  Future<Either<Failure, UserEntity>> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final user = await _remoteDataSource.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      await _cacheHelper.setProfileCompleted(false);
      return Right(user);
    } on FirebaseAuthException catch (e) {
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } on FirebaseException catch (e) {
      return Left(FirebaseErrorMapper.mapFirebaseException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    try {
      final user = await _remoteDataSource.login(
        email: email,
        password: password,
      );
      await _cacheHelper.setProfileCompleted(user.profileCompleted);
      return Right(user);
    } on FirebaseAuthException catch (e) {
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } on FirebaseException catch (e) {
      return Left(FirebaseErrorMapper.mapFirebaseException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    try {
      final user = await _remoteDataSource.signInWithGoogle();
      await _cacheHelper.setProfileCompleted(user.profileCompleted);
      return Right(user);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'sign-in-cancelled') {
        return const Left(ServerFailure('Sign-in cancelled.'));
      }
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } on FirebaseException catch (e) {
      return Left(FirebaseErrorMapper.mapFirebaseException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, Unit>> resetPassword({required String email}) async {
    try {
      await _remoteDataSource.resetPassword(email: email);
      return const Right(unit);
    } on FirebaseAuthException catch (e) {
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await _remoteDataSource.logout();
      await _cacheHelper.clearUserSession();
      await ProfileCvService.clearTemporaryFiles();
      return const Right(unit);
    } on FirebaseAuthException catch (e) {
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, bool>> checkEmailVerified() async {
    try {
      final isVerified = await _remoteDataSource.checkEmailVerified();
      return Right(isVerified);
    } on FirebaseAuthException catch (e) {
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, Unit>> resendVerificationEmail() async {
    try {
      await _remoteDataSource.resendVerificationEmail();
      return const Right(unit);
    } on FirebaseAuthException catch (e) {
      return Left(FirebaseErrorMapper.mapAuthException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }
}
