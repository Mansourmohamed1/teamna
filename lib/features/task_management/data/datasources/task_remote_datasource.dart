import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';

abstract class TaskRemoteDataSource {
  Stream<List<ProjectTaskModel>> watchTasks(String projectId);
  Stream<List<TaskCommentModel>> watchComments(String projectId, String taskId);
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  );
  Future<String> createTask(ProjectTaskModel task);
  Future<String?> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  });
  Future<String?> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  });
  Future<String> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  });
  Future<String> addComment({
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
  Future<String> submitTaskForReview({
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

class TaskRemoteDataSourceImpl implements TaskRemoteDataSource {
  TaskRemoteDataSourceImpl({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  CollectionReference<Map<String, dynamic>> _tasks(String projectId) =>
      _firestore.collection('projects').doc(projectId).collection('tasks');

  @override
  Stream<List<ProjectTaskModel>> watchTasks(String projectId) =>
      _tasks(projectId)
          .orderBy('updatedAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => ProjectTaskModel.fromFirestore(doc.id, doc.data()),
                )
                .where((task) => !task.isArchived)
                .toList(),
          );

  @override
  Stream<List<TaskCommentModel>> watchComments(
    String projectId,
    String taskId,
  ) => _tasks(projectId)
      .doc(taskId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => TaskCommentModel.fromFirestore(doc.id, doc.data()))
            .toList(),
      );

  @override
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  ) => _tasks(projectId)
      .doc(taskId)
      .collection('activity')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => TaskActivityModel.fromFirestore(doc.id, doc.data()))
            .toList(),
      );

  @override
  Future<String> createTask(ProjectTaskModel task) async {
    final projectRef = _firestore.collection('projects').doc(task.projectId);
    final taskCollection = _tasks(task.projectId);
    final requestedTaskId = task.id.trim();
    final taskRef = requestedTaskId.isEmpty
        ? taskCollection.doc()
        : taskCollection.doc(requestedTaskId);
    final activityRef = taskRef.collection('activity').doc();

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      final existingTaskSnap = await transaction.get(taskRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      if (existingTaskSnap.exists) {
        final existing = existingTaskSnap.data() ?? const <String, dynamic>{};
        if (existing['creationRequestId'] == taskRef.id &&
            existing['projectId'] == task.projectId &&
            existing['reporterId'] == task.reporterId) {
          // The prior create committed and its response was lost. Reusing its
          // stable document ID safely completes the retry without resetting
          // task state or writing another activity record.
          return;
        }
        throw StateError('A task with this creation ID already exists.');
      }
      final projectStatus = (projectSnap.data()!['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (projectStatus == 'completed' || projectStatus == 'archived') {
        throw Exception('Cannot create tasks in a $projectStatus project.');
      }

      transaction.set(taskRef, {
        ...task.toCreateMap(),
        'creationRequestId': taskRef.id,
      });
      transaction.set(activityRef, {
        'actorId': task.reporterId,
        'type': 'task_created',
        'details': {'title': task.title.trim()},
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return taskRef.id;
  }

  @override
  Future<String?> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    final activity = taskRef.collection('activity').doc();
    final changed = await _firestore.runTransaction<bool>((transaction) async {
      final current = await transaction.get(taskRef);
      if (!current.exists) {
        throw Exception('Task not found.');
      }
      if (current.data()?['archivedAt'] != null) {
        throw Exception('Archived tasks cannot be updated.');
      }
      final before = (current.data()?['status'] ?? 'todo').toString();
      if (before == status.name) {
        return false;
      }
      transaction.update(taskRef, {
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(activity, {
        'actorId': actorId,
        'type': status == ProjectTaskStatus.done
            ? 'task_completed'
            : 'status_changed',
        'details': {'from': before, 'to': status.name},
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
    return changed ? activity.id : null;
  }

  @override
  Future<String?> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    final activity = taskRef.collection('activity').doc();
    final changed = await _firestore.runTransaction<bool>((transaction) async {
      final taskSnapshot = await transaction.get(taskRef);
      if (!taskSnapshot.exists) {
        throw Exception('Task not found.');
      }
      final previousAssignee = taskSnapshot.data()?['assigneeId']?.toString();
      if (previousAssignee == assigneeId) {
        return false;
      }
      transaction.update(taskRef, {
        'assigneeId': assigneeId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(activity, {
        'actorId': actorId,
        'type': 'assignee_changed',
        'details': {'from': previousAssignee, 'to': assigneeId},
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
    return changed ? activity.id : null;
  }

  @override
  Future<String> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) async {
    final reference = _tasks(task.projectId).doc(task.id);
    final activity = reference.collection('activity').doc();
    await _firestore.runTransaction((transaction) async {
      final previous = await transaction.get(reference);
      if (!previous.exists) throw Exception('Task not found.');
      final before = previous.data()!;
      transaction.update(reference, {
        'title': task.title.trim(),
        'description': task.description.trim(),
        'type': task.type.name,
        'priority': task.priority.name,
        'assigneeId': task.assigneeId,
        'dueDate': task.dueDate == null
            ? null
            : Timestamp.fromDate(task.dueDate!),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(activity, {
        'actorId': actorId,
        'type': 'task_updated',
        'details': {
          'titleChanged': before['title'] != task.title.trim(),
          'assigneeChanged': before['assigneeId'] != task.assigneeId,
          'priorityChanged': before['priority'] != task.priority.name,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    return activity.id;
  }

  @override
  Future<String> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
    String? requestId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    final comments = taskRef.collection('comments');
    final cleanRequestId = requestId?.trim();
    if (cleanRequestId != null &&
        !RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(cleanRequestId)) {
      throw ArgumentError.value(
        requestId,
        'requestId',
        'Must be a 16–128 character URL-safe id.',
      );
    }
    final comment = cleanRequestId == null || cleanRequestId.isEmpty
        ? comments.doc()
        : comments.doc(cleanRequestId);
    final activity = taskRef
        .collection('activity')
        .doc('comment_${comment.id}');
    final cleanContent = content.trim();
    if (cleanContent.isEmpty) {
      throw ArgumentError.value(content, 'content', 'Comment cannot be empty.');
    }

    await _firestore.runTransaction((transaction) async {
      final taskSnapshot = await transaction.get(taskRef);
      final existingComment = await transaction.get(comment);
      if (!taskSnapshot.exists) throw StateError('Task not found.');
      if (existingComment.exists) {
        final existing = existingComment.data() ?? const <String, dynamic>{};
        final sameRequest =
            existing['authorId'] == authorId &&
            existing['content'] == cleanContent &&
            existing['parentCommentId'] == parentCommentId;
        if (sameRequest) return;
        throw StateError('This comment request ID was already used.');
      }

      transaction.set(comment, {
        'authorId': authorId,
        'content': cleanContent,
        'parentCommentId': parentCommentId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': null,
      });
      transaction.set(activity, {
        'actorId': authorId,
        'type': 'comment_added',
        'details': {'commentId': comment.id},
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(taskRef, {'updatedAt': FieldValue.serverTimestamp()});
    });
    return comment.id;
  }

  @override
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    final batch = _firestore.batch();
    batch.update(taskRef, {
      'archivedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(taskRef.collection('activity').doc(), {
      'actorId': actorId,
      'type': 'task_archived',
      'details': {},
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  MediaUploadService get _uploadService => CloudinaryUploadService();

  @override
  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  ) {
    return _tasks(projectId)
        .doc(taskId)
        .collection('submissions')
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => TaskSubmissionModel.fromFirestore(
                  doc.id,
                  projectId,
                  taskId,
                  doc.data(),
                ),
              )
              .toList(),
        );
  }

  @override
  Future<String> uploadSubmissionAttachment({
    required File file,
    required UploadFileType fileType,
    void Function(double progress)? onProgress,
  }) {
    return _uploadService.uploadFile(
      file: file,
      fileType: fileType,
      folder: 'task_submissions',
      onProgress: onProgress,
    );
  }

  @override
  Future<String> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String submissionId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    final cleanSubmissionId = submissionId.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(cleanSubmissionId)) {
      throw ArgumentError.value(
        submissionId,
        'submissionId',
        'Must be a 16–128 character URL-safe id.',
      );
    }
    final submissionRef = taskRef
        .collection('submissions')
        .doc(cleanSubmissionId);
    await _firestore.runTransaction((tx) async {
      final taskSnap = await tx.get(taskRef);
      final existingSubmissionSnap = await tx.get(submissionRef);
      if (!taskSnap.exists || taskSnap.data() == null) {
        throw StateError('Task not found.');
      }

      if (existingSubmissionSnap.exists) {
        final existing = existingSubmissionSnap.data()!;
        final sameRequest =
            existing['submittedBy'] == userId &&
            (existing['notes'] ?? '').toString() == notes.trim() &&
            _attachmentsMatch(existing['attachments'], attachments);
        if (sameRequest) {
          // The same request may be retried after Firestore committed but the
          // response was lost. Returning its ID keeps the retry idempotent,
          // including if a reviewer has already changed its status.
          return;
        }
        throw StateError('This submission request ID was already used.');
      }

      final data = taskSnap.data()!;
      if (data['archivedAt'] != null) {
        throw StateError('Archived tasks cannot be submitted.');
      }
      final assigneeId = (data['assigneeId'] ?? '').toString().trim();
      if (assigneeId != userId) {
        throw StateError('Only the assigned member can submit this task.');
      }
      if (notes.trim().isEmpty && attachments.isEmpty) {
        throw ArgumentError('Please provide submission notes or proof.');
      }
      final status = (data['status'] ?? '').toString();
      if (status == ProjectTaskStatus.inReview.name) {
        throw StateError('A submission is already pending review.');
      }
      if (status == ProjectTaskStatus.done.name) {
        throw StateError('This task is already completed.');
      }

      tx.set(submissionRef, {
        'submittedBy': userId,
        'submittedAt': FieldValue.serverTimestamp(),
        'notes': notes.trim(),
        'attachments': attachments.map((a) => a.toMap()).toList(),
        'status': TaskSubmissionStatus.pending.name,
        'reviewedBy': null,
        'reviewedAt': null,
        'reviewComment': null,
      });

      tx.update(taskRef, {
        'status': ProjectTaskStatus.inReview.name,
        'latestSubmissionId': cleanSubmissionId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(
        taskRef.collection('activity').doc('submission_$cleanSubmissionId'),
        {
          'actorId': userId,
          'type': 'task_submitted_for_review',
          'details': {'submissionId': submissionRef.id},
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    });
    return cleanSubmissionId;
  }

  bool _attachmentsMatch(dynamic raw, List<TaskAttachmentModel> requested) {
    if (raw is! List || raw.length != requested.length) return false;
    for (var index = 0; index < requested.length; index++) {
      final item = raw[index];
      if (item is! Map) return false;
      final stored = Map<String, dynamic>.from(item);
      final expected = requested[index];
      if ((stored['name'] ?? '').toString() != expected.name ||
          (stored['url'] ?? '').toString() != expected.url ||
          (stored['type'] ?? '').toString() != expected.type ||
          (stored['size'] as num?)?.toInt() != expected.size) {
        return false;
      }
    }
    return true;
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
    final trimmedComment = comment?.trim() ?? '';
    if (!approved && trimmedComment.isEmpty) {
      throw ArgumentError(
        'A review comment is required when requesting changes.',
      );
    }

    final taskRef = _tasks(projectId).doc(taskId);
    final submissionRef = taskRef.collection('submissions').doc(submissionId);

    await _firestore.runTransaction((tx) async {
      final subSnap = await tx.get(submissionRef);
      if (!subSnap.exists || subSnap.data() == null) {
        throw StateError('Submission not found.');
      }
      final subData = subSnap.data()!;
      if (subData['submittedBy'] == reviewerId) {
        throw StateError('You cannot review your own submission.');
      }
      if (subData['status'] != TaskSubmissionStatus.pending.name) {
        throw StateError('This submission has already been reviewed.');
      }

      final nextSubmissionStatus = approved
          ? TaskSubmissionStatus.approved.name
          : TaskSubmissionStatus.changesRequested.name;
      final nextTaskStatus = approved
          ? ProjectTaskStatus.done.name
          : ProjectTaskStatus.inProgress.name;

      tx.update(submissionRef, {
        'status': nextSubmissionStatus,
        'reviewedBy': reviewerId,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewComment': trimmedComment.isEmpty ? null : trimmedComment,
      });

      tx.update(taskRef, {
        'status': nextTaskStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(taskRef.collection('activity').doc(), {
        'actorId': reviewerId,
        'type': approved
            ? 'submission_approved'
            : 'submission_changes_requested',
        'details': {
          'submissionId': submissionId,
          if (trimmedComment.isNotEmpty) 'comment': trimmedComment,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
