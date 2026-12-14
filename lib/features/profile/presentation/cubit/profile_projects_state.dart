import 'package:equatable/equatable.dart';
import 'package:t2mna/features/profile/domain/entities/profile_project_entity.dart';

sealed class ProfileProjectsState extends Equatable {
  const ProfileProjectsState();

  @override
  List<Object?> get props => [];
}

final class ProfileProjectsInitial extends ProfileProjectsState {
  const ProfileProjectsInitial();
}

final class ProfileProjectsLoading extends ProfileProjectsState {
  const ProfileProjectsLoading();
}

final class ProfileProjectsLoaded extends ProfileProjectsState {
  const ProfileProjectsLoaded({
    required this.projects,
    required this.stats,
  });

  final List<ProfileProjectEntity> projects;
  final ProfileProjectStats stats;

  @override
  List<Object?> get props => [projects, stats];
}

final class ProfileProjectsError extends ProfileProjectsState {
  const ProfileProjectsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
