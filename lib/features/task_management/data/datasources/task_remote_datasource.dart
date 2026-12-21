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
    final taskRef = _tasks(task.projectId).doc();
    final activityRef = taskRef.collection('activity').doc();

    await _firestore.runTransaction((transaction) async {
      final projectSnap = await transaction.get(projectRef);
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('Project not found.');
      }
      final projectStatus = (projectSnap.data()!['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (projectStatus == 'completed' || projectStatus == 'archived') {
        throw Exception(
          'Cannot create tasks in a $projectStatus project.',
        );
      }

      transaction.set(taskRef, task.toCreateMap());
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
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(taskRef);
      if (!current.exists) {
        throw Exception('Task not found.');
      }
      if (current.data()?['archivedAt'] != null) {
        throw Exception('Archived tasks cannot be updated.');
      }
      final before = (current.data()?['status'] ?? 'todo').toString();
      if (before == status.name) {
        return;
      }
      transaction.update(taskRef, {
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(taskRef.collection('activity').doc(), {
        'actorId': actorId,
        'type': status == ProjectTaskStatus.done
            ? 'task_completed'
            : 'status_changed',
        'details': {'from': before, 'to': status.name},
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    await _firestore.runTransaction((transaction) async {
      final taskSnapshot = await transaction.get(taskRef);
      if (!taskSnapshot.exists) {
        throw Exception('Task not found.');
      }
      final previousAssignee = taskSnapshot.data()?['assigneeId']?.toString();
      if (previousAssignee == assigneeId) {
        return;
      }
      transaction.update(taskRef, {
        'assigneeId': assigneeId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(taskRef.collection('activity').doc(), {
        'actorId': actorId,
        'type': 'assignee_changed',
        'details': {'from': previousAssignee, 'to': assigneeId},
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) async {
    final reference = _tasks(task.projectId).doc(task.id);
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
      transaction.set(reference.collection('activity').doc(), {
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
  }

  @override
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    final batch = _firestore.batch();
    batch.set(taskRef.collection('comments').doc(), {
      'authorId': authorId,
      'content': content.trim(),
      'parentCommentId': parentCommentId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
    });
    batch.set(taskRef.collection('activity').doc(), {
      'actorId': authorId,
      'type': 'comment_added',
      'details': {},
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(taskRef, {'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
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
  Future<void> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) async {
    final taskRef = _tasks(projectId).doc(taskId);
    await _firestore.runTransaction((tx) async {
      final taskSnap = await tx.get(taskRef);
      if (!taskSnap.exists || taskSnap.data() == null) {
        throw StateError('Task not found.');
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

      final submissionRef = taskRef.collection('submissions').doc();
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
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(taskRef.collection('activity').doc(), {
        'actorId': userId,
        'type': 'task_submitted_for_review',
        'details': {'submissionId': submissionRef.id},
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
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
