part of 'workspace_overview_cubit.dart';

sealed class WorkspaceOverviewState extends Equatable {
  const WorkspaceOverviewState();

  @override
  List<Object?> get props => [];
}

final class WorkspaceOverviewInitial extends WorkspaceOverviewState {
  const WorkspaceOverviewInitial();
}

final class WorkspaceOverviewLoading extends WorkspaceOverviewState {
  const WorkspaceOverviewLoading();
}

final class WorkspaceOverviewLoaded extends WorkspaceOverviewState {
  final WorkspaceOverviewSummary summary;
  final bool isRefreshing;
  final String? tasksErrorMessage;

  const WorkspaceOverviewLoaded({
    required this.summary,
    this.isRefreshing = false,
    this.tasksErrorMessage,
  });

  WorkspaceOverviewLoaded copyWith({
    WorkspaceOverviewSummary? summary,
    bool? isRefreshing,
    String? tasksErrorMessage,
    bool clearTasksError = false,
  }) {
    return WorkspaceOverviewLoaded(
      summary: summary ?? this.summary,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      tasksErrorMessage: clearTasksError
          ? null
          : (tasksErrorMessage ?? this.tasksErrorMessage),
    );
  }

  @override
  List<Object?> get props => [summary, isRefreshing, tasksErrorMessage];
}

final class WorkspaceOverviewMissing extends WorkspaceOverviewState {
  final String message;

  const WorkspaceOverviewMissing({
    this.message = 'This project workspace is unavailable or was removed.',
  });

  @override
  List<Object?> get props => [message];
}

final class WorkspaceOverviewError extends WorkspaceOverviewState {
  final String message;

  const WorkspaceOverviewError({required this.message});

  @override
  List<Object?> get props => [message];
}
