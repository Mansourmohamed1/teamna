import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskSubmissionStatus { pending, approved, changesRequested }

TaskSubmissionStatus taskSubmissionStatusFromValue(String? value) {
  return TaskSubmissionStatus.values.firstWhere(
    (s) => s.name == value,
    orElse: () => TaskSubmissionStatus.pending,
  );
}

DateTime? _submissionDate(dynamic value) => value is Timestamp
    ? value.toDate()
    : value is DateTime
    ? value
    : null;

class TaskAttachmentModel {
  const TaskAttachmentModel({
    required this.name,
    required this.url,
    required this.type,
    required this.size,
    this.uploadedAt,
  });

  final String name;
  final String url;
  final String type; // 'image' | 'pdf'
  final int size;
  final DateTime? uploadedAt;

  bool get isImage => type.toLowerCase() == 'image';

  factory TaskAttachmentModel.fromMap(Map<String, dynamic> map) {
    return TaskAttachmentModel(
      name: (map['name'] ?? '').toString(),
      url: (map['url'] ?? '').toString(),
      type: (map['type'] ?? 'image').toString(),
      size: (map['size'] is num) ? (map['size'] as num).toInt() : 0,
      uploadedAt: _submissionDate(map['uploadedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'url': url,
    'type': type,
    'size': size,
    'uploadedAt': uploadedAt != null
        ? Timestamp.fromDate(uploadedAt!)
        : Timestamp.now(),
  };
}

class TaskSubmissionModel {
  const TaskSubmissionModel({
    required this.id,
    required this.taskId,
    required this.projectId,
    required this.submittedBy,
    required this.submittedAt,
    required this.notes,
    required this.attachments,
    required this.status,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewComment,
  });

  final String id;
  final String taskId;
  final String projectId;
  final String submittedBy;
  final DateTime? submittedAt;
  final String notes;
  final List<TaskAttachmentModel> attachments;
  final TaskSubmissionStatus status;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? reviewComment;

  factory TaskSubmissionModel.fromFirestore(
    String id,
    String projectId,
    String taskId,
    Map<String, dynamic> map,
  ) {
    final rawAttachments = map['attachments'];
    final attachments = rawAttachments is List
        ? rawAttachments
              .whereType<Map>()
              .map(
                (e) =>
                    TaskAttachmentModel.fromMap(Map<String, dynamic>.from(e)),
              )
              .toList()
        : const <TaskAttachmentModel>[];

    return TaskSubmissionModel(
      id: id,
      taskId: taskId,
      projectId: projectId,
      submittedBy: (map['submittedBy'] ?? '').toString(),
      submittedAt: _submissionDate(map['submittedAt']),
      notes: (map['notes'] ?? '').toString(),
      attachments: attachments,
      status: taskSubmissionStatusFromValue(map['status']?.toString()),
      reviewedBy: map['reviewedBy']?.toString(),
      reviewedAt: _submissionDate(map['reviewedAt']),
      reviewComment: map['reviewComment']?.toString(),
    );
  }
}
