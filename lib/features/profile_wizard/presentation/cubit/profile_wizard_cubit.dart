import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/profile_wizard/domain/repo/profile_wizard_repo.dart';

import '../../data/model/profile_wizard_data.dart';
import 'profile_wizard_state.dart';

class ProfileWizardCubit extends Cubit<ProfileWizardState> {
  final ProfileWizardRepository _repository;

  ProfileWizardCubit(this._repository) : super(const ProfileWizardInitial());

  void loadDraftInto(ProfileWizardData data) {
    final draft = _repository.getDraft();
    if (draft != null) {
      data.loadFromDraft(draft);
    }
  }

  Future<void> saveDraft(ProfileWizardData data) => _repository.saveDraft(data);

  Future<void> submitProfile({
    required ProfileWizardData data,
    required bool withVerification,
  }) async {
    emit(const ProfileWizardLoading());
    final result = await _repository.submitProfile(
      data: data,
      withVerification: withVerification,
    );
    result.fold(
      (failure) => emit(ProfileWizardError(failure.messageKey)),
      (_) => emit(
        ProfileWizardSubmitted(
          isPendingVerification: withVerification && data.filePath != null,
        ),
      ),
    );
  }

  Future<void> skipProfile() async {
    emit(const ProfileWizardLoading());
    final result = await _repository.skipProfile();
    result.fold(
      (failure) => emit(ProfileWizardError(failure.messageKey)),
      (_) => emit(const ProfileWizardSkipped()),
    );
  }
}
