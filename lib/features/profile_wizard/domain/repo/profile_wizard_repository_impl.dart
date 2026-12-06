import 'package:dartz/dartz.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:teamna/core/cache/cache_helper.dart';
import 'package:teamna/core/errors/error_keys.dart';
import 'package:teamna/core/errors/failures.dart';
import 'package:teamna/core/errors/firebase_error_mapper.dart';
import 'package:teamna/features/profile_wizard/data/data_sources/remoteDataSource.dart';
import 'package:teamna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:teamna/features/profile_wizard/domain/repo/profile_wizard_repo.dart';

class ProfileWizardRepositoryImpl implements ProfileWizardRepository {
  final ProfileWizardRemoteDataSource _remoteDataSource;
  final CacheHelper _cacheHelper;

  ProfileWizardRepositoryImpl(this._remoteDataSource, this._cacheHelper);

  @override
  Future<Either<Failure, Unit>> submitProfile({
    required ProfileWizardData data,
    required bool withVerification,
  }) async {
    try {
      await _remoteDataSource.submitProfile(
        data: data,
        withVerification: withVerification,
      );
      await _cacheHelper.setProfileCompleted(true);
      await _cacheHelper.clearWizardDraft();
      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(FirebaseErrorMapper.mapFirebaseException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<Either<Failure, Unit>> skipProfile() async {
    try {
      await _remoteDataSource.skipProfile();
      await _cacheHelper.setProfileCompleted(true);
      await _cacheHelper.clearWizardDraft();
      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(FirebaseErrorMapper.mapFirebaseException(e));
    } catch (_) {
      return const Left(ServerFailure(ErrorKeys.unexpectedError));
    }
  }

  @override
  Future<void> saveDraft(ProfileWizardData data) =>
      _cacheHelper.saveWizardDraft(data.toDraftMap());

  @override
  Map<String, dynamic>? getDraft() => _cacheHelper.getWizardDraft();
}