import 'package:cloud_firestore/cloud_firestore.dart';

enum ProjectTaskStatus { todo, inProgress, inReview, blocked, done }

enum ProjectTaskType { task, bug, feature, subtask }

enum ProjectTaskPriority { low, medium, high, urgent }

ProjectTaskStatus projectTaskStatusFromValue(String? value) {
  return ProjectTaskStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => ProjectTaskStatus.todo,
  );
}

ProjectTaskType projectTaskTypeFromValue(String? value) {
  return ProjectTaskType.values.firstWhere(
    (type) => type.name == value,
    orElse: () => ProjectTaskType.task,
  );
}

ProjectTaskPriority projectTaskPriorityFromValue(String? value) {
  return ProjectTaskPriority.values.firstWhere(
    (priority) => priority.name == value,
    orElse: () => ProjectTaskPriority.medium,
  );
}

DateTime? _date(dynamic value) => value is Timestamp
    ? value.toDate()
    : value is DateTime
    ? value
    : null;

class ProjectTaskModel {
  const ProjectTaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.type,
    required this.priority,
    required this.status,
    required this.reporterId,
    required this.createdAt,
    required this.updatedAt,
    this.assigneeId,
    this.dueDate,
    this.parentTaskId,
    this.archivedAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final ProjectTaskType type;
  final ProjectTaskPriority priority;
  final ProjectTaskStatus status;
  final String reporterId;
  final String? assigneeId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? dueDate;
  final String? parentTaskId;
  final DateTime? archivedAt;

  bool get isArchived => archivedAt != null;

  factory ProjectTaskModel.fromFirestore(String id, Map<String, dynamic> map) {
    return ProjectTaskModel(
      id: id,
      projectId: (map['projectId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      type: projectTaskTypeFromValue(map['type']?.toString()),
      priority: projectTaskPriorityFromValue(map['priority']?.toString()),
      status: projectTaskStatusFromValue(map['status']?.toString()),
      reporterId: (map['reporterId'] ?? '').toString(),
      assigneeId: map['assigneeId']?.toString(),
      createdAt: _date(map['createdAt']),
      updatedAt: _date(map['updatedAt']),
      dueDate: _date(map['dueDate']),
      parentTaskId: map['parentTaskId']?.toString(),
      archivedAt: _date(map['archivedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() => {
    'projectId': projectId,
    'title': title.trim(),
    'description': description.trim(),
    'type': type.name,
    'priority': priority.name,
    'status': status.name,
    'reporterId': reporterId,
    'assigneeId': assigneeId,
    'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate!),
    'parentTaskId': parentTaskId,
    'archivedAt': null,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class TaskCommentModel {
  const TaskCommentModel({
    required this.id,
    required this.authorId,
    required this.content,
    this.parentCommentId,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String authorId;
  final String content;
  final String? parentCommentId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory TaskCommentModel.fromFirestore(String id, Map<String, dynamic> map) =>
      TaskCommentModel(
        id: id,
        authorId: (map['authorId'] ?? '').toString(),
        content: (map['content'] ?? '').toString(),
        parentCommentId: map['parentCommentId']?.toString(),
        createdAt: _date(map['createdAt']),
        updatedAt: _date(map['updatedAt']),
      );
}

class TaskActivityModel {
  const TaskActivityModel({
    required this.id,
    required this.actorId,
    required this.type,
    required this.createdAt,
    this.details = const {},
  });

  final String id;
  final String actorId;
  final String type;
  final DateTime? createdAt;
  final Map<String, dynamic> details;

  factory TaskActivityModel.fromFirestore(
    String id,
    Map<String, dynamic> map,
  ) => TaskActivityModel(
    id: id,
    actorId: (map['actorId'] ?? '').toString(),
    type: (map['type'] ?? '').toString(),
    createdAt: _date(map['createdAt']),
    details: Map<String, dynamic>.from(map['details'] ?? const {}),
  );
}
