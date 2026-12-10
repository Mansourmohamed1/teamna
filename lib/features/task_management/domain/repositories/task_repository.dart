import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

abstract class TaskRepository {
  Stream<List<ProjectTaskModel>> watchTasks(String projectId);
  Stream<List<TaskCommentModel>> watchComments(String projectId, String taskId);
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  );
  Future<String> createTask(ProjectTaskModel task);
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  });
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  });
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  });
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
  });
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  });
}
