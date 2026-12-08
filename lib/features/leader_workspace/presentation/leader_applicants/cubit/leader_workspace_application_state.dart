
part of 'leader_workspace_application_cubit.dart';

sealed class LeaderWorkspaceApplicationState extends Equatable {
  const LeaderWorkspaceApplicationState();

  @override
  List<Object?> get props => [];
}

final class LeaderWorkspaceApplicationInitial
    extends LeaderWorkspaceApplicationState {
  const LeaderWorkspaceApplicationInitial();
}

final class LeaderWorkspaceApplicationLoading
    extends LeaderWorkspaceApplicationState {
  const LeaderWorkspaceApplicationLoading();
}

final class LeaderWorkspaceApplicationError
    extends LeaderWorkspaceApplicationState {
  final String message;

  const LeaderWorkspaceApplicationError({
    required this.message,
  });

  @override
  List<Object?> get props => [message];
}

final class LeaderWorkspaceApplicationSuccess
    extends LeaderWorkspaceApplicationState {
  final List<ProjectApplicationModel> applications;

  const LeaderWorkspaceApplicationSuccess({
    required this.applications,
  });

  @override
  List<Object?> get props => [applications];
}
