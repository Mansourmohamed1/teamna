import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_chat/data/direct_chat_repository.dart';
import 'package:t2mna/features/project_chat/domain/direct_conversation.dart';
import 'package:t2mna/features/project_chat/presentation/personal_messages_screen.dart';

class _InboxRepository implements DirectChatRepository {
  int subscriptions = 0;
  bool failFirst = false;

  @override
  Stream<List<DirectConversation>> watchUserConversations(String uid) {
    subscriptions++;
    if (failFirst && subscriptions == 1) {
      return Stream.error(StateError('temporarily unavailable'));
    }
    return Stream.value([
      DirectConversation(
        id: 'dm_alice_bob',
        participantIds: ['alice', 'bob'],
        participantNames: {'bob': 'Bob'},
        lastMessage: 'Hello',
        unreadCounts: {'alice': 2},
      ),
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('inbox retries a failed subscription and filters locally', (
    tester,
  ) async {
    final repository = _InboxRepository()..failFirst = true;
    await tester.pumpWidget(
      MaterialApp(
        home: PersonalMessagesScreen(
          currentUid: 'alice',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load conversations.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repository.subscriptions, 2);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pumpAndSettle();
    expect(find.text('No matching conversations'), findsOneWidget);
    expect(repository.subscriptions, 2);
  });
}
