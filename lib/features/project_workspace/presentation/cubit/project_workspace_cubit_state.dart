part of 'project_workspace_cubit_cubit.dart';

@immutable
sealed class ProjectWorkspaceCubitState {}

class ProjectWorkspaceCubitInitial extends ProjectWorkspaceCubitState {}

class ProjectWorkspaceCubitLoading extends ProjectWorkspaceCubitState {}

class ProjectWorkspaceCubitSuccess extends ProjectWorkspaceCubitState {
  final List<ProjectWorkspaceModel> projects;
  final Map<String, UserProfileModel> memberProfiles;
  final Map<String, WorkspaceProjectTaskStats> taskStats;

  ProjectWorkspaceCubitSuccess(
    this.projects, {
    this.memberProfiles = const {},
    this.taskStats = const {},
  });
}

class ProjectWorkspaceCubitError extends ProjectWorkspaceCubitState {
  final String message;

  ProjectWorkspaceCubitError(this.message);
}
