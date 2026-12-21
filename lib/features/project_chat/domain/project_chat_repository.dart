import 'project_chat_message.dart';

abstract interface class ProjectChatRepository {
  Stream<List<ProjectChatMessage>> watchLatest(String projectId);
  Future<List<ProjectChatMessage>> loadOlder(String projectId);
  Future<void> send({
    required String projectId,
    required String senderId,
    required String senderName,
    String? photoUrl,
    required String text,
  });
  Future<void> deleteMessage({
    required String projectId,
    required String messageId,
  });
  Stream<DateTime?> watchLastRead(String projectId, String uid);
  Future<void> markRead(String projectId, String uid);
  Stream<ProjectChatMessage?> watchLatestMessage(String projectId);
}
