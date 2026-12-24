import 'dart:async';
import 'dart:io';

import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';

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
  void _enqueueTaskEvent(
    String eventId,
    String endpoint,
    String projectId,
    String taskId, {
    String? eventType,
    Map<String, dynamic> extra = const {},
  }) {
    if (getIt.isRegistered<NotificationOutboxService>()) {
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId: eventId,
          endpoint: endpoint,
          payload: {
            'projectId': projectId,
            'taskId': taskId,
            if (eventType != null) 'eventType': eventType,
            ...extra,
          },
        ),
      );
    }
  }

  @override
  Future<String> createTask(ProjectTaskModel task) async {
    final taskId = await _remoteDataSource.createTask(task);
    _enqueueTaskEvent(
      'task_created_${task.projectId}_$taskId',
      '/events/task-created',
      task.projectId,
      taskId,
      eventType: 'task_created',
    );
    return taskId;
  }

  @override
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) async {
    final operationId = await _remoteDataSource.updateStatus(
      projectId: projectId,
      taskId: taskId,
      status: status,
      actorId: actorId,
    );
    if (operationId == null) return;
    _enqueueTaskEvent(
      'task_status_${projectId}_${taskId}_$operationId',
      '/events/task-updated',
      projectId,
      taskId,
      eventType: 'task_status_changed',
    );
  }

  @override
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) async {
    final operationId = await _remoteDataSource.updateAssignee(
      projectId: projectId,
      taskId: taskId,
      actorId: actorId,
      assigneeId: assigneeId,
    );
    if (operationId == null) return;
    _enqueueTaskEvent(
      'task_assignee_${projectId}_${taskId}_$operationId',
      '/events/task-updated',
      projectId,
      taskId,
      eventType: assigneeId == null ? 'task_updated' : 'task_assigned',
    );
  }

  @override
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) async {
    final operationId = await _remoteDataSource.updateTask(
      task: task,
      actorId: actorId,
    );
    _enqueueTaskEvent(
      'task_updated_${task.projectId}_${task.id}_$operationId',
      '/events/task-updated',
      task.projectId,
      task.id,
    );
  }

  @override
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
    String? requestId,
  }) async {
    final commentId = await _remoteDataSource.addComment(
      projectId: projectId,
      taskId: taskId,
      authorId: authorId,
      content: content,
      parentCommentId: parentCommentId,
      requestId: requestId,
    );
    _enqueueTaskEvent(
      'task_comment_${projectId}_${taskId}_$commentId',
      '/events/task-comment-created',
      projectId,
      taskId,
      eventType: 'task_comment_created',
    );
  }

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
    required String submissionId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) async {
    final committedSubmissionId = await _remoteDataSource.submitTaskForReview(
      projectId: projectId,
      taskId: taskId,
      userId: userId,
      submissionId: submissionId,
      notes: notes,
      attachments: attachments,
    );
    // The leaders/reporter must hear about it even when their app is closed.
    _enqueueTaskEvent(
      'task_review_${projectId}_${taskId}_$committedSubmissionId',
      '/events/task-updated',
      projectId,
      taskId,
      eventType: 'task_submitted_for_review',
    );
  }

  @override
  Future<void> reviewSubmission({
    required String projectId,
    required String taskId,
    required String submissionId,
    required String reviewerId,
    required bool approved,
    String? comment,
  }) async {
    await _remoteDataSource.reviewSubmission(
      projectId: projectId,
      taskId: taskId,
      submissionId: submissionId,
      reviewerId: reviewerId,
      approved: approved,
      comment: comment,
    );
    _enqueueTaskEvent(
      'task_result_${submissionId}_${approved ? 'approved' : 'changes'}',
      '/events/task-updated',
      projectId,
      taskId,
      eventType: 'task_review_result',
      extra: {'submissionId': submissionId},
    );
  }
}
