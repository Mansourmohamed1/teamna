part of 'task_cubit.dart';

class TaskState extends Equatable {
  const TaskState({
    this.loading = false,
    this.submitting = false,
    this.tasks = const [],
    this.error,
  });
  final bool loading;
  final bool submitting;
  final List<ProjectTaskModel> tasks;
  final String? error;
  TaskState copyWith({
    bool? loading,
    bool? submitting,
    List<ProjectTaskModel>? tasks,
    String? error,
    bool clearError = false,
  }) => TaskState(
    loading: loading ?? this.loading,
    submitting: submitting ?? this.submitting,
    tasks: tasks ?? this.tasks,
    error: clearError ? null : error ?? this.error,
  );
  @override
  List<Object?> get props => [loading, submitting, tasks, error];
}
