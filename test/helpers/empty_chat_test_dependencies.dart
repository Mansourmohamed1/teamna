import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/project_chat/data/direct_chat_repository.dart';
import 'package:t2mna/features/project_chat/domain/direct_conversation.dart';
import 'package:t2mna/features/project_chat/domain/project_chat_message.dart';
import 'package:t2mna/features/project_chat/domain/project_chat_repository.dart';

class EmptyDirectChat implements DirectChatRepository {
  @override
  Stream<List<DirectConversation>> watchUserConversations(String uid) =>
      Stream.value(const []);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class EmptyProjectChat implements ProjectChatRepository {
  @override
  Stream<ProjectChatMessage?> watchLatestMessage(String projectId) =>
      Stream.value(null);
  @override
  Stream<DateTime?> watchLastRead(String projectId, String uid) =>
      Stream.value(null);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void registerEmptyChatDependencies() {
  sl.registerSingleton<DirectChatRepository>(EmptyDirectChat());
  sl.registerSingleton<ProjectChatRepository>(EmptyProjectChat());
}

void unregisterEmptyChatDependencies() {
  sl.unregister<DirectChatRepository>();
  sl.unregister<ProjectChatRepository>();
}
