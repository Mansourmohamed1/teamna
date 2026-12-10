import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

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
    final taskRef = _tasks(task.projectId).doc();
    final activityRef = taskRef.collection('activity').doc();
    final batch = _firestore.batch();
    batch.set(taskRef, task.toCreateMap());
    batch.set(activityRef, {
      'actorId': task.reporterId,
      'type': 'task_created',
      'details': {'title': task.title.trim()},
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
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
}
