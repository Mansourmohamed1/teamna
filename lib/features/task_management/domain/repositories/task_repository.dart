import 'dart:io';

import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';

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
    String? requestId,
  });
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  });
  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  );
  Future<String> uploadSubmissionAttachment({
    required File file,
    required UploadFileType fileType,
    void Function(double progress)? onProgress,
  });
  Future<void> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String submissionId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  });
  Future<void> reviewSubmission({
    required String projectId,
    required String taskId,
    required String submissionId,
    required String reviewerId,
    required bool approved,
    String? comment,
  });
}
