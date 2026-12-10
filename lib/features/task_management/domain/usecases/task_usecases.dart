import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/domain/repositories/task_repository.dart';

class TaskUseCases {
  const TaskUseCases(this._repository);
  final TaskRepository _repository;
  Stream<List<ProjectTaskModel>> watchTasks(String projectId) =>
      _repository.watchTasks(projectId);
  Stream<List<TaskCommentModel>> watchComments(
    String projectId,
    String taskId,
  ) => _repository.watchComments(projectId, taskId);
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  ) => _repository.watchActivity(projectId, taskId);
  Future<String> createTask(ProjectTaskModel task) =>
      _repository.createTask(task);
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) => _repository.updateStatus(
    projectId: projectId,
    taskId: taskId,
    status: status,
    actorId: actorId,
  );
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) => _repository.updateAssignee(
    projectId: projectId,
    taskId: taskId,
    actorId: actorId,
    assigneeId: assigneeId,
  );
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) => _repository.updateTask(task: task, actorId: actorId);
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
  }) => _repository.addComment(
    projectId: projectId,
    taskId: taskId,
    authorId: authorId,
    content: content,
    parentCommentId: parentCommentId,
  );
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  }) => _repository.archiveTask(
    projectId: projectId,
    taskId: taskId,
    actorId: actorId,
  );
}
