import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectChatMessage {
  const ProjectChatMessage({
    required this.id,
    required this.projectId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.senderPhotoUrl,
    this.type = 'text',
    this.deleted = false,
    this.deletedAt,
    this.replyToId,
    this.pending = false,
    this.failed = false,
  });

  final String id;
  final String projectId;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;
  final String text;
  final DateTime createdAt;
  final String type;
  final bool deleted;
  final DateTime? deletedAt;
  final String? replyToId;
  final bool pending;
  final bool failed;

  factory ProjectChatMessage.fromMap(String id, Map<String, dynamic> data) =>
      ProjectChatMessage(
        id: id,
        projectId: (data['projectId'] ?? '').toString(),
        senderId: (data['senderId'] ?? '').toString(),
        senderName: (data['senderName'] ?? '').toString(),
        senderPhotoUrl: data['senderPhotoUrl']?.toString(),
        text: (data['text'] ?? '').toString(),
        createdAt:
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        type: (data['type'] ?? 'text').toString(),
        deleted: data['deleted'] == true,
        deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
        replyToId: data['replyToId']?.toString(),
      );

  ProjectChatMessage copyWith({bool? pending, bool? failed}) =>
      ProjectChatMessage(
        id: id,
        projectId: projectId,
        senderId: senderId,
        senderName: senderName,
        senderPhotoUrl: senderPhotoUrl,
        text: text,
        createdAt: createdAt,
        type: type,
        deleted: deleted,
        deletedAt: deletedAt,
        replyToId: replyToId,
        pending: pending ?? this.pending,
        failed: failed ?? this.failed,
      );
}
