import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_chat/domain/project_chat_message.dart';
import 'package:t2mna/features/project_chat/domain/project_chat_repository.dart';
import 'package:t2mna/features/project_chat/presentation/project_chat_cubit.dart';

void main() {
  group('ProjectChatCubit', () {
    late _FakeChatRepository repository;
    late ProjectChatCubit cubit;

    setUp(() {
      repository = _FakeChatRepository();
      cubit = ProjectChatCubit(repository, 'p1')..start();
    });
    tearDown(() async {
      await cubit.close();
      await repository.dispose();
    });

    test('streams live messages', () async {
      final message = _message('m1', 'Hello');
      repository.messages.add([message]);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.messages.single.text, 'Hello');
      expect(cubit.state.loading, isFalse);
    });

    test(
      'ignores empty text and sends a trimmed message optimistically',
      () async {
        expect(await cubit.send(uid: 'u1', name: 'User', text: '   '), isFalse);
        expect(repository.sentTexts, isEmpty);
        final result = await cubit.send(
          uid: 'u1',
          name: 'User',
          text: ' hello ',
        );
        expect(result, isTrue);
        expect(repository.sentTexts, ['hello']);
      },
    );

    test('keeps a failed message available for retry', () async {
      repository.failNextSend = true;
      expect(
        await cubit.send(uid: 'u1', name: 'User', text: 'retry me'),
        isFalse,
      );
      final failed = cubit.state.messages.single;
      expect(failed.failed, isTrue);
      await cubit.retry(failed, uid: 'u1', name: 'User');
      expect(repository.sentTexts, ['retry me', 'retry me']);
      expect(cubit.state.messages.where((m) => m.failed), isEmpty);
    });

    test('loads older messages and updates pagination state', () async {
      repository.messages.add(List.generate(30, (i) => _message('m$i', '$i')));
      await Future<void>.delayed(Duration.zero);
      repository.older = [_message('older', 'Older')];
      await cubit.loadOlder();
      expect(cubit.state.messages.any((m) => m.id == 'older'), isTrue);
      expect(cubit.state.hasOlder, isFalse);
    });
  });
}

ProjectChatMessage _message(String id, String text) => ProjectChatMessage(
  id: id,
  projectId: 'p1',
  senderId: 'u1',
  senderName: 'User',
  text: text,
  createdAt: DateTime(2025),
);

class _FakeChatRepository implements ProjectChatRepository {
  final messages = StreamController<List<ProjectChatMessage>>.broadcast();
  final sentTexts = <String>[];
  List<ProjectChatMessage> older = [];
  bool failNextSend = false;

  @override
  Stream<List<ProjectChatMessage>> watchLatest(String projectId) =>
      messages.stream;
  @override
  Future<List<ProjectChatMessage>> loadOlder(String projectId) async => older;
  @override
  Future<void> send({
    required String projectId,
    required String senderId,
    required String senderName,
    String? photoUrl,
    required String text,
  }) async {
    sentTexts.add(text);
    if (failNextSend) {
      failNextSend = false;
      throw StateError('send failed');
    }
  }

  @override
  Future<void> deleteMessage({
    required String projectId,
    required String messageId,
  }) async {}
  @override
  Stream<DateTime?> watchLastRead(String projectId, String uid) =>
      const Stream.empty();
  @override
  Future<void> markRead(String projectId, String uid) async {}
  @override
  Stream<ProjectChatMessage?> watchLatestMessage(String projectId) =>
      const Stream.empty();
  Future<void> dispose() => messages.close();
}
