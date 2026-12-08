
part of 'user_profile_cubit.dart';

sealed class UserProfileState extends Equatable {
  const UserProfileState();

  @override
  List<Object?> get props => [];
}

final class UserProfileInitial extends UserProfileState {
  const UserProfileInitial();
}

final class UserProfileLoading extends UserProfileState {
  const UserProfileLoading();
}

final class UserProfileSuccess extends UserProfileState {
  final UserProfileModel profile;

  const UserProfileSuccess({
    required this.profile,
  });

  @override
  List<Object?> get props => [profile];
}

final class UserProfileError extends UserProfileState {
  final String message;

  const UserProfileError({
    required this.message,
  });

  @override
  List<Object?> get props => [message];
}
