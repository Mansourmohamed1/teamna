
part of 'project_workspace_cubit_cubit.dart';

@immutable
sealed class ProjectWorkspaceCubitState {}

class ProjectWorkspaceCubitInitial
    extends ProjectWorkspaceCubitState {}

class ProjectWorkspaceCubitLoading
    extends ProjectWorkspaceCubitState {}

class ProjectWorkspaceCubitSuccess
    extends ProjectWorkspaceCubitState {
  final List<ProjectWorkspaceModel> projects;

  ProjectWorkspaceCubitSuccess(this.projects);
}

class ProjectWorkspaceCubitError
    extends ProjectWorkspaceCubitState {
  final String message;

  ProjectWorkspaceCubitError(this.message);
}
