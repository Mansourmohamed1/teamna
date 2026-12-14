import 'dart:io';

import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/task_management/data/datasources/task_remote_datasource.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({TaskRemoteDataSource? remoteDataSource})
    : _remoteDataSource = remoteDataSource ?? TaskRemoteDataSourceImpl();
  final TaskRemoteDataSource _remoteDataSource;
  @override
  Stream<List<ProjectTaskModel>> watchTasks(String projectId) =>
      _remoteDataSource.watchTasks(projectId);
  @override
  Stream<List<TaskCommentModel>> watchComments(
    String projectId,
    String taskId,
  ) => _remoteDataSource.watchComments(projectId, taskId);
  @override
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  ) => _remoteDataSource.watchActivity(projectId, taskId);
  @override
  Future<String> createTask(ProjectTaskModel task) =>
      _remoteDataSource.createTask(task);
  @override
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) => _remoteDataSource.updateStatus(
    projectId: projectId,
    taskId: taskId,
    status: status,
    actorId: actorId,
  );
  @override
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) => _remoteDataSource.updateAssignee(
    projectId: projectId,
    taskId: taskId,
    actorId: actorId,
    assigneeId: assigneeId,
  );
  @override
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) => _remoteDataSource.updateTask(task: task, actorId: actorId);
  @override
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
  }) => _remoteDataSource.addComment(
    projectId: projectId,
    taskId: taskId,
    authorId: authorId,
    content: content,
    parentCommentId: parentCommentId,
  );
  @override
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  }) => _remoteDataSource.archiveTask(
    projectId: projectId,
    taskId: taskId,
    actorId: actorId,
  );

  @override
  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  ) => _remoteDataSource.watchSubmissions(projectId, taskId);

  @override
  Future<String> uploadSubmissionAttachment({
    required File file,
    required UploadFileType fileType,
    void Function(double progress)? onProgress,
  }) => _remoteDataSource.uploadSubmissionAttachment(
    file: file,
    fileType: fileType,
    onProgress: onProgress,
  );

  @override
  Future<void> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) => _remoteDataSource.submitTaskForReview(
    projectId: projectId,
    taskId: taskId,
    userId: userId,
    notes: notes,
    attachments: attachments,
  );

  @override
  Future<void> reviewSubmission({
    required String projectId,
    required String taskId,
    required String submissionId,
    required String reviewerId,
    required bool approved,
    String? comment,
  }) => _remoteDataSource.reviewSubmission(
    projectId: projectId,
    taskId: taskId,
    submissionId: submissionId,
    reviewerId: reviewerId,
    approved: approved,
    comment: comment,
  );
}
