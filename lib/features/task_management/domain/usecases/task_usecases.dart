import 'dart:io';

import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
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
    String? requestId,
  }) => _repository.addComment(
    projectId: projectId,
    taskId: taskId,
    authorId: authorId,
    content: content,
    parentCommentId: parentCommentId,
    requestId: requestId,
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

  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  ) => _repository.watchSubmissions(projectId, taskId);

  Future<String> uploadSubmissionAttachment({
    required File file,
    required UploadFileType fileType,
    void Function(double progress)? onProgress,
  }) => _repository.uploadSubmissionAttachment(
    file: file,
    fileType: fileType,
    onProgress: onProgress,
  );

  Future<void> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String submissionId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) => _repository.submitTaskForReview(
    projectId: projectId,
    taskId: taskId,
    userId: userId,
    submissionId: submissionId,
    notes: notes,
    attachments: attachments,
  );

  Future<void> reviewSubmission({
    required String projectId,
    required String taskId,
    required String submissionId,
    required String reviewerId,
    required bool approved,
    String? comment,
  }) => _repository.reviewSubmission(
    projectId: projectId,
    taskId: taskId,
    submissionId: submissionId,
    reviewerId: reviewerId,
    approved: approved,
    comment: comment,
  );
}
