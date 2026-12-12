import 'package:dartz/dartz.dart';
import 'package:t2mna/core/Errors/failures.dart';

import '../../data/model/profile_wizard_data.dart';

abstract class ProfileWizardRepository {
  Future<Either<Failure, Unit>> submitProfile({
    required ProfileWizardData data,
    required bool withVerification,
  });

  Future<Either<Failure, Unit>> skipProfile();

  Future<void> saveDraft(ProfileWizardData data);
  Map<String, dynamic>? getDraft();
}
