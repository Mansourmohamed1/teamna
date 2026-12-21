import 'package:dartz/dartz.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:t2mna/core/Errors/error_keys.dart';
import 'package:t2mna/core/Errors/failures.dart';
import 'package:t2mna/core/Errors/firebase_error_mapper.dart';
import 'package:t2mna/core/cache/cache_helper.dart';
import 'package:t2mna/features/profile_wizard/data/data_sources/profile_wizard_remote_data_source.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:t2mna/features/profile_wizard/domain/repo/profile_wizard_repo.dart';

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
