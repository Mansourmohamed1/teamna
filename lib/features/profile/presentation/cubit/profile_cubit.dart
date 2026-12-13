import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/entities/profile_display_mode.dart';
import 'package:t2mna/features/profile/domain/usecases/profile_usecases.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._useCases) : super(const ProfileInitial());

  final ProfileUseCases _useCases;
  StreamSubscription<UserProfileModel>? _subscription;

  Future<void> loadProfile({
    required ProfileDisplayMode mode,
    String? userId,
  }) async {
    await _subscription?.cancel();
    if (isClosed) return;
    emit(const ProfileLoading());

    final stream = mode == ProfileDisplayMode.owner
        ? _useCases.watchMyProfile()
        : _useCases.watchUserProfile(userId ?? '');

    _subscription = stream.listen(
      (profile) {
        if (isClosed) return;
        emit(ProfileLoaded(profile: profile, mode: mode));
      },
      onError: (error) {
        if (isClosed) return;
        emit(ProfileError(error.toString()));
      },
    );
  }

  Future<bool> saveProfile(
    UserProfileModel updatedProfile, {
    File? newImage,
  }) async {
    final current = state;
    if (current is ProfileLoaded) {
      emit(current.copyWith(isSaving: true));
    }

    try {
      var profileToSave = updatedProfile;
      if (newImage != null) {
        final uploadedUrl = await _useCases.uploadProfileImage(newImage);
        profileToSave = profileToSave.copyWith(photoUrl: uploadedUrl);
      }

      await _useCases.updateProfile(profileToSave);

      if (!isClosed && state is ProfileLoaded) {
        final loaded = state as ProfileLoaded;
        emit(
          loaded.copyWith(
            profile: profileToSave,
            isSaving: false,
            saveSuccessMessage: 'Profile updated successfully',
          ),
        );
      }
      return true;
    } catch (e) {
      if (!isClosed && state is ProfileLoaded) {
        final loaded = state as ProfileLoaded;
        emit(
          loaded.copyWith(
            isSaving: false,
            saveErrorMessage: 'Failed to update profile: $e',
          ),
        );
      }
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
