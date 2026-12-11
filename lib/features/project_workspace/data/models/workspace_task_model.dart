import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum WorkspaceTaskStatus { todo, inProgress, inReview, blocked, done }

extension WorkspaceTaskStatusX on WorkspaceTaskStatus {
  String get label {
    switch (this) {
      case WorkspaceTaskStatus.todo:
        return 'To Do';
      case WorkspaceTaskStatus.inProgress:
        return 'In Progress';
      case WorkspaceTaskStatus.inReview:
        return 'In Review';
      case WorkspaceTaskStatus.blocked:
        return 'Blocked';
      case WorkspaceTaskStatus.done:
        return 'Done';
    }
  }

  /// Maps to existing `WorkspaceBoard` 4-filter indices:
  /// 0 = To Do, 1 = In Progress, 2 = Blocked, 3 = Done.
  int get boardFilterIndex {
    switch (this) {
      case WorkspaceTaskStatus.todo:
        return 0;
      case WorkspaceTaskStatus.inProgress:
      case WorkspaceTaskStatus.inReview:
        return 1;
      case WorkspaceTaskStatus.blocked:
        return 2;
      case WorkspaceTaskStatus.done:
        return 3;
    }
  }
}

class WorkspaceTaskModel extends Equatable {
  final String id;
  final String projectId;
  final String title;
  final String description;
  final WorkspaceTaskStatus status;
  final bool isArchived;
  final String assigneeId;
  final List<String> assigneeIds;
  final String assigneeName;
  final String createdBy;
  final String updatedBy;
  final String updatedByName;
  final String category;
  final String blockerReason;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  const WorkspaceTaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    this.description = '',
    required this.status,
    this.isArchived = false,
    this.assigneeId = '',
    this.assigneeIds = const [],
    this.assigneeName = '',
    this.createdBy = '',
    this.updatedBy = '',
    this.updatedByName = '',
    this.category = '',
    this.blockerReason = '',
    this.dueDate,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  factory WorkspaceTaskModel.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final rawStatus = (data['status'] ?? 'todo')
        .toString()
        .trim()
        .toLowerCase();
    final isArchived =
        (data['isArchived'] as bool?) == true ||
        (data['archived'] as bool?) == true ||
        data['archivedAt'] != null ||
        rawStatus == 'archived';

    final primaryAssignee =
        (data['assigneeId'] ?? data['assignedTo'] ?? data['ownerId'] ?? '')
            .toString()
            .trim();
    final extraAssignees = _parseStringList(data['assigneeIds']);
    final mergedAssignees = <String>{
      if (primaryAssignee.isNotEmpty) primaryAssignee,
      ...extraAssignees,
    }.toList();

    return WorkspaceTaskModel(
      id: docId,
      projectId: (data['projectId'] ?? '').toString().trim(),
      title: (data['title'] ?? data['taskTitle'] ?? data['name'] ?? '')
          .toString()
          .trim(),
      description: (data['description'] ?? data['note'] ?? '')
          .toString()
          .trim(),
      status: parseStatus(rawStatus),
      isArchived: isArchived,
      assigneeId: primaryAssignee,
      assigneeIds: mergedAssignees,
      assigneeName: (data['assigneeName'] ?? data['ownerName'] ?? '')
          .toString()
          .trim(),
      createdBy:
          (data['createdBy'] ??
                  data['createdByUserId'] ??
                  data['reporterId'] ??
                  '')
              .toString()
              .trim(),
      updatedBy: (data['updatedBy'] ?? data['actorId'] ?? '').toString().trim(),
      updatedByName: (data['updatedByName'] ?? data['actorName'] ?? '')
          .toString()
          .trim(),
      category: (data['category'] ?? data['priority'] ?? '').toString().trim(),
      blockerReason: (data['blockerReason'] ?? data['reason'] ?? '')
          .toString()
          .trim(),
      dueDate: parseDate(data['dueDate'] ?? data['dueAt'] ?? data['deadline']),
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
      completedAt: parseDate(data['completedAt']),
    );
  }

  static WorkspaceTaskStatus parseStatus(String rawStatus) {
    final normalized = rawStatus.trim().toLowerCase().replaceAll('-', '_');
    switch (normalized) {
      case 'in_progress':
      case 'in progress':
      case 'progress':
      case 'doing':
        return WorkspaceTaskStatus.inProgress;
      case 'in_review':
      case 'in review':
      case 'review':
        return WorkspaceTaskStatus.inReview;
      case 'blocked':
        return WorkspaceTaskStatus.blocked;
      case 'done':
      case 'completed':
      case 'complete':
      case 'closed':
        return WorkspaceTaskStatus.done;
      case 'todo':
      case 'to_do':
      case 'to do':
      case 'open':
      case 'pending':
      default:
        return WorkspaceTaskStatus.todo;
    }
  }

  static DateTime? parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .where((item) => item != null)
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  bool isAssignedTo(String userId) {
    if (userId.isEmpty) return false;
    return assigneeId == userId || assigneeIds.contains(userId);
  }

  DateTime? get latestActivityTime => completedAt ?? updatedAt ?? createdAt;

  bool isOverdue(DateTime referenceNow) {
    if (isArchived || status == WorkspaceTaskStatus.done || dueDate == null) {
      return false;
    }
    final due = dueDate!;
    final isDateOnly = due.hour == 0 && due.minute == 0 && due.second == 0;
    if (isDateOnly) {
      final startOfToday = DateTime(
        referenceNow.year,
        referenceNow.month,
        referenceNow.day,
      );
      return due.isBefore(startOfToday);
    }
    return due.isBefore(referenceNow);
  }

  bool isDueSoon(
    DateTime referenceNow, {
    Duration window = const Duration(days: 3),
  }) {
    if (isArchived || status == WorkspaceTaskStatus.done || dueDate == null) {
      return false;
    }
    if (isOverdue(referenceNow)) return false;

    final startOfToday = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
    );
    final windowEnd = startOfToday
        .add(window)
        .add(const Duration(hours: 23, minutes: 59, seconds: 59));
    return !dueDate!.isAfter(windowEnd);
  }

  @override
  List<Object?> get props => [
    id,
    projectId,
    title,
    description,
    status,
    isArchived,
    assigneeId,
    assigneeIds,
    assigneeName,
    createdBy,
    updatedBy,
    updatedByName,
    category,
    blockerReason,
    dueDate,
    createdAt,
    updatedAt,
    completedAt,
  ];
}
