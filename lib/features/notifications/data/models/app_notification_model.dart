import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';

class AppNotificationModel extends AppNotificationEntity {
  const AppNotificationModel({
    required super.id,
    required super.recipientId,
    required super.type,
    required super.category,
    required super.title,
    required super.body,
    required super.createdAt,
    required super.isRead,
    super.readAt,
    super.isArchived,
    super.archivedAt,
    super.deletedAt,
    super.actorId,
    super.actorName,
    super.projectId,
    super.taskId,
    super.applicationId,
    super.handoffId,
    super.relatedEntityType,
    super.relatedEntityId,
    super.navigationTarget,
    super.eventId,
  });

  factory AppNotificationModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return AppNotificationModel.fromMap(data, docId: doc.id);
  }

  factory AppNotificationModel.fromMap(
    Map<String, dynamic> data, {
    String? docId,
  }) {
    return AppNotificationModel(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? (data['id'] as String).trim()
          : (docId ?? ''),
      recipientId: (data['recipientId'] as String?)?.trim() ?? '',
      type: NotificationType.fromRaw(data['type'] as String?),
      category: _parseCategory(data['category'] as String?),
      title: (data['title'] as String?)?.trim() ?? 'Notification',
      body: (data['body'] as String?)?.trim() ?? '',
      createdAt: _parseTimestamp(data['createdAt']) ?? DateTime.now(),
      isRead: data['isRead'] == true,
      readAt: _parseTimestamp(data['readAt']),
      isArchived: data['isArchived'] == true,
      archivedAt: _parseTimestamp(data['archivedAt']),
      deletedAt: _parseTimestamp(data['deletedAt']),
      actorId: _nonEmpty(data['actorId']),
      actorName: _nonEmpty(data['actorName']),
      projectId: _nonEmpty(data['projectId']),
      taskId: _nonEmpty(data['taskId']),
      applicationId: _nonEmpty(data['applicationId']),
      handoffId: _nonEmpty(data['handoffId']),
      relatedEntityType: _nonEmpty(data['relatedEntityType']),
      relatedEntityId: _nonEmpty(data['relatedEntityId']),
      navigationTarget: _nonEmpty(data['navigationTarget']),
      eventId: _nonEmpty(data['eventId']),
    );
  }

  static NotificationCategory _parseCategory(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'projects':
        return NotificationCategory.projects;
      case 'tasks':
        return NotificationCategory.tasks;
      case 'team':
        return NotificationCategory.team;
      default:
        return NotificationCategory.all;
    }
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String? _nonEmpty(dynamic value) {
    final clean = value?.toString().trim() ?? '';
    return clean.isEmpty ? null : clean;
  }
}
