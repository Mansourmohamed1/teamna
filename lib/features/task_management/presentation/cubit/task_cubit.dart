import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';

part 'task_state.dart';

class TaskCubit extends Cubit<TaskState> {
  TaskCubit(this._useCases) : super(const TaskState());
  final TaskUseCases _useCases;
  StreamSubscription<List<ProjectTaskModel>>? _tasksSubscription;
  int _watchGeneration = 0;

  void watchTasks(String projectId) {
    final generation = ++_watchGeneration;
    final previous = _tasksSubscription;
    _tasksSubscription = null;
    if (previous != null) unawaited(previous.cancel());
    emit(state.copyWith(loading: true, tasks: const [], clearError: true));
    _tasksSubscription = _useCases
        .watchTasks(projectId)
        .listen(
          (tasks) {
            if (!isClosed && generation == _watchGeneration) {
              emit(state.copyWith(loading: false, tasks: tasks));
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!isClosed && generation == _watchGeneration) {
              emit(state.copyWith(loading: false, error: error.toString()));
            }
          },
        );
  }

  Future<void> createTask(ProjectTaskModel task) =>
      _run(() => _useCases.createTask(task));
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) => _run(
    () => _useCases.updateStatus(
      projectId: projectId,
      taskId: taskId,
      status: status,
      actorId: actorId,
    ),
  );
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  }) => _run(
    () => _useCases.archiveTask(
      projectId: projectId,
      taskId: taskId,
      actorId: actorId,
    ),
  );
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) => _run(
    () => _useCases.updateAssignee(
      projectId: projectId,
      taskId: taskId,
      actorId: actorId,
      assigneeId: assigneeId,
    ),
  );
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) => _run(() => _useCases.updateTask(task: task, actorId: actorId));

  Future<void> _run(Future<void> Function() action) async {
    if (state.submitting) return;
    emit(state.copyWith(submitting: true, clearError: true));
    try {
      await action();
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(submitting: false, error: error.toString()));
      }
      return;
    }
    if (!isClosed) emit(state.copyWith(submitting: false));
  }

  @override
  Future<void> close() async {
    ++_watchGeneration;
    await _tasksSubscription?.cancel();
    return super.close();
  }
}
