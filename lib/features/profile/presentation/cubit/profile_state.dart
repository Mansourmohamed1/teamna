import 'package:equatable/equatable.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/domain/entities/profile_display_mode.dart';

abstract class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

class ProfileLoaded extends ProfileState {
  const ProfileLoaded({
    required this.profile,
    required this.mode,
    this.isSaving = false,
    this.saveSuccessMessage,
    this.saveErrorMessage,
  });

  final UserProfileModel profile;
  final ProfileDisplayMode mode;
  final bool isSaving;
  final String? saveSuccessMessage;
  final String? saveErrorMessage;

  ProfileLoaded copyWith({
    UserProfileModel? profile,
    ProfileDisplayMode? mode,
    bool? isSaving,
    String? saveSuccessMessage,
    String? saveErrorMessage,
  }) {
    return ProfileLoaded(
      profile: profile ?? this.profile,
      mode: mode ?? this.mode,
      isSaving: isSaving ?? this.isSaving,
      saveSuccessMessage: saveSuccessMessage,
      saveErrorMessage: saveErrorMessage,
    );
  }

  @override
  List<Object?> get props => [
    profile,
    mode,
    isSaving,
    saveSuccessMessage,
    saveErrorMessage,
  ];
}

class ProfileError extends ProfileState {
  const ProfileError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
