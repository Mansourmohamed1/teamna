import 'package:equatable/equatable.dart';

sealed class ProfileWizardState extends Equatable {
  const ProfileWizardState();

  @override
  List<Object?> get props => [];
}

final class ProfileWizardInitial extends ProfileWizardState {
  const ProfileWizardInitial();
}

final class ProfileWizardLoading extends ProfileWizardState {
  const ProfileWizardLoading();
}

final class ProfileWizardSubmitted extends ProfileWizardState {
  final bool isPendingVerification;
  const ProfileWizardSubmitted({required this.isPendingVerification});

  @override
  List<Object?> get props => [isPendingVerification];
}

final class ProfileWizardSkipped extends ProfileWizardState {
  const ProfileWizardSkipped();
}

final class ProfileWizardError extends ProfileWizardState {
  final String message;
  const ProfileWizardError(this.message);

  @override
  List<Object?> get props => [message];
}
