import 'package:cloud_firestore/cloud_firestore.dart';

enum WorkspaceHandoffStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  completed,
}

enum WorkspaceHandoffType { responsibilityTransfer, leaveProject }

class WorkspaceHandoff {
  const WorkspaceHandoff({
    required this.id,
    required this.projectId,
    required this.initiatorId,
    required this.receiverId,
    required this.type,
    required this.title,
    required this.description,
    required this.status,
    required this.relatedTaskIds,
    this.createdAt,
    this.updatedAt,
    this.respondedAt,
    this.reason,
  });

  final String id;
  final String projectId;
  final String initiatorId;
  final String receiverId;
  final WorkspaceHandoffType type;
  final String title;
  final String description;
  final WorkspaceHandoffStatus status;
  final List<String> relatedTaskIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? respondedAt;
  final String? reason;

  factory WorkspaceHandoff.fromFirestore(String id, Map<String, dynamic> map) {
    DateTime? date(dynamic value) => value is Timestamp ? value.toDate() : null;
    return WorkspaceHandoff(
      id: id,
      projectId: (map['projectId'] ?? '').toString(),
      initiatorId: (map['initiatorId'] ?? '').toString(),
      receiverId: (map['receiverId'] ?? '').toString(),
      type: WorkspaceHandoffType.values.firstWhere(
        (item) => item.name == map['type'],
        orElse: () => WorkspaceHandoffType.responsibilityTransfer,
      ),
      title: (map['title'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      status: WorkspaceHandoffStatus.values.firstWhere(
        (item) => item.name == map['status'],
        orElse: () => WorkspaceHandoffStatus.pending,
      ),
      relatedTaskIds: List<String>.from(map['relatedTaskIds'] ?? const []),
      createdAt: date(map['createdAt']),
      updatedAt: date(map['updatedAt']),
      respondedAt: date(map['respondedAt']),
      reason: map['reason']?.toString(),
    );
  }

  Map<String, dynamic> toCreateMap() => {
    'projectId': projectId,
    'initiatorId': initiatorId,
    'receiverId': receiverId,
    'type': type.name,
    'title': title.trim(),
    'description': description.trim(),
    'status': WorkspaceHandoffStatus.pending.name,
    'relatedTaskIds': relatedTaskIds,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'respondedAt': null,
    'reason': null,
  };
}
