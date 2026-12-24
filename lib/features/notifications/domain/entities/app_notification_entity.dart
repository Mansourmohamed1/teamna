import 'package:equatable/equatable.dart';

enum NotificationCategory { all, unread, archived, projects, tasks, team }

enum NotificationType {
  applicationCreated,
  applicationReceived,
  applicationAccepted,
  applicationRejected,
  memberAdded,
  memberJoined,
  memberRoleChanged,
  memberRemoved,
  taskCreated,
  taskAssigned,
  taskStatusChanged,
  taskCompleted,
  taskBlocked,
  taskUpdated,
  taskComment,
  taskCommentCreated,
  handoffCreated,
  handoffReceived,
  handoffUpdated,
  projectUpdated,
  meetingCreated,
  meetingRescheduled,
  meetingCancelled,
  meetingReminder,
  unknown;

  static NotificationType fromRaw(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'application_created':
        return NotificationType.applicationCreated;
      case 'application_received':
        return NotificationType.applicationReceived;
      case 'application_accepted':
        return NotificationType.applicationAccepted;
      case 'application_rejected':
        return NotificationType.applicationRejected;
      case 'member_added':
        return NotificationType.memberAdded;
      case 'member_joined':
        return NotificationType.memberJoined;
      case 'member_role_changed':
        return NotificationType.memberRoleChanged;
      case 'member_removed':
        return NotificationType.memberRemoved;
      case 'meeting_created':
        return NotificationType.meetingCreated;
      case 'meeting_rescheduled':
        return NotificationType.meetingRescheduled;
      case 'meeting_cancelled':
        return NotificationType.meetingCancelled;
      case 'meeting_reminder':
        return NotificationType.meetingReminder;
      case 'task_created':
        return NotificationType.taskCreated;
      case 'task_assigned':
        return NotificationType.taskAssigned;
      case 'task_status_changed':
        return NotificationType.taskStatusChanged;
      case 'task_completed':
        return NotificationType.taskCompleted;
      case 'task_blocked':
        return NotificationType.taskBlocked;
      case 'task_updated':
        return NotificationType.taskUpdated;
      case 'task_comment':
        return NotificationType.taskComment;
      case 'task_comment_created':
        return NotificationType.taskCommentCreated;
      case 'handoff_created':
        return NotificationType.handoffCreated;
      case 'handoff_received':
        return NotificationType.handoffReceived;
      case 'handoff_updated':
        return NotificationType.handoffUpdated;
      case 'project_updated':
        return NotificationType.projectUpdated;
      default:
        return NotificationType.unknown;
    }
  }
}

class AppNotificationEntity extends Equatable {
  const AppNotificationEntity({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.readAt,
    this.isArchived = false,
    this.archivedAt,
    this.deletedAt,
    this.actorId,
    this.actorName,
    this.projectId,
    this.taskId,
    this.applicationId,
    this.handoffId,
    this.relatedEntityType,
    this.relatedEntityId,
    this.navigationTarget,
    this.eventId,
  });

  final String id;
  final String recipientId;
  final NotificationType type;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final DateTime? readAt;
  final bool isArchived;
  final DateTime? archivedAt;
  final DateTime? deletedAt;
  final String? actorId;
  final String? actorName;
  final String? projectId;
  final String? taskId;
  final String? applicationId;
  final String? handoffId;
  final String? relatedEntityType;
  final String? relatedEntityId;
  final String? navigationTarget;
  final String? eventId;

  AppNotificationEntity copyWith({
    bool? isRead,
    DateTime? readAt,
    bool? isArchived,
    DateTime? archivedAt,
    DateTime? deletedAt,
  }) {
    return AppNotificationEntity(
      id: id,
      recipientId: recipientId,
      type: type,
      category: category,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      isArchived: isArchived ?? this.isArchived,
      archivedAt: archivedAt ?? this.archivedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      actorId: actorId,
      actorName: actorName,
      projectId: projectId,
      taskId: taskId,
      applicationId: applicationId,
      handoffId: handoffId,
      relatedEntityType: relatedEntityType,
      relatedEntityId: relatedEntityId,
      navigationTarget: navigationTarget,
      eventId: eventId,
    );
  }

  @override
  List<Object?> get props => [
    id,
    recipientId,
    type,
    category,
    title,
    body,
    createdAt,
    isRead,
    readAt,
    isArchived,
    archivedAt,
    deletedAt,
    actorId,
    actorName,
    projectId,
    taskId,
    applicationId,
    handoffId,
    relatedEntityType,
    relatedEntityId,
    navigationTarget,
    eventId,
  ];
}
