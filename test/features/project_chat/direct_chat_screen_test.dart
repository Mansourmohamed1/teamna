import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/features/project_chat/data/direct_chat_repository.dart';
import 'package:t2mna/features/project_chat/domain/direct_chat_drafts.dart';
import 'package:t2mna/features/project_chat/domain/direct_conversation.dart';
import 'package:t2mna/features/project_chat/presentation/direct_chat_screen.dart';

class _ChatRepository implements DirectChatRepository {
  String? openedPeer;
  String? watchedId;
  String? sentText;
  final sentMessageIds = <String?>[];
  int readCalls = 0;
  int initCalls = 0;
  bool offline = false;
  bool failSend = true;
  int sendCalls = 0;
  Completer<void>? pendingSend;
  Stream<List<DirectMessage>>? messageStream;

  @override
  Stream<List<DirectConversation>> watchUserConversations(String uid) =>
      const Stream.empty();

  @override
  Future<DirectConversation> getOrCreateConversation({
    required String currentUid,
    required String currentName,
    String? currentPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
  }) async {
    initCalls++;
    openedPeer = peerUid;
    if (offline) throw const SocketException('offline');
    return const DirectConversation(
      id: 'dm_alice_bob',
      participantIds: ['alice', 'bob'],
    );
  }

  @override
  Stream<List<DirectMessage>> watchMessages(
    String conversationId, {
    int limit = 50,
  }) {
    watchedId = conversationId;
    return messageStream ??
        Stream.value([
          DirectMessage(
            id: 'message1',
            conversationId: conversationId,
            senderId: 'bob',
            senderName: 'Bob',
            text: 'Earlier message',
            createdAt: DateTime(2026),
          ),
        ]);
  }

  @override
  Future<void> markRead(String conversationId, String uid) async {
    readCalls++;
  }

  @override
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String peerUid,
    required String text,
    String? messageId,
  }) async {
    sendCalls++;
    sentText = text;
    sentMessageIds.add(messageId);
    if (pendingSend != null) await pendingSend!.future;
    if (failSend) throw StateError('send failed');
  }
}

void main() {
  testWidgets('reconnects cached chat without losing the draft', (
    tester,
  ) async {
    final connectivity = ConnectivityService(probe: () async => true);
    final repository = _ChatRepository()..offline = true;
    await tester.pumpWidget(
      MaterialApp(
        home: DirectChatScreen(
          drafts: DirectChatDrafts(),
          currentUid: 'alice',
          currentName: 'Alice',
          peerUid: 'bob',
          peerName: 'Bob',
          repository: repository,
          connectivity: connectivity,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Showing cached history'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Keep this draft');
    repository.offline = false;
    connectivity.statusNotifier.value = ConnectivityStatus.offline;
    connectivity.statusNotifier.value = ConnectivityStatus.online;
    await tester.pumpAndSettle();
    expect(repository.initCalls, 2);
    expect(find.text('Keep this draft'), findsOneWidget);
    expect(find.textContaining('Showing cached history'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    connectivity.dispose();
  });
  testWidgets('shows empty history and retries a failed message stream', (
    tester,
  ) async {
    final repository = _ChatRepository()
      ..failSend = false
      ..messageStream = Stream.error(StateError('unavailable'));
    await tester.pumpWidget(
      MaterialApp(
        home: DirectChatScreen(
          drafts: DirectChatDrafts(),
          currentUid: 'alice',
          currentName: 'Alice',
          peerUid: 'bob',
          peerName: 'Bob',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load messages.'), findsOneWidget);
    repository.messageStream = Stream.value(const []);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Start the conversation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('restores an unsent draft when reopening the conversation', (
    tester,
  ) async {
    final drafts = DirectChatDrafts();
    final repository = _ChatRepository();
    Widget screen() => MaterialApp(
      home: DirectChatScreen(
        currentUid: 'alice',
        currentName: 'Alice',
        peerUid: 'bob',
        peerName: 'Bob',
        repository: repository,
        drafts: drafts,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Unfinished message');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Unfinished message'), findsOneWidget);
    expect(repository.sendCalls, 0);
  });

  testWidgets('prevents duplicate sends while a message is pending', (
    tester,
  ) async {
    final repository = _ChatRepository()
      ..failSend = false
      ..pendingSend = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: DirectChatScreen(
          drafts: DirectChatDrafts(),
          currentUid: 'alice',
          currentName: 'Alice',
          peerUid: 'bob',
          peerName: 'Bob',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.send_rounded),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(repository.sendCalls, 1);
    expect(find.byIcon(Icons.send_rounded), findsNothing);
    repository.pendingSend!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
    expect(repository.sendCalls, 1);
  });
  testWidgets(
    'shows cached history during an outage and retries without losing the draft',
    (tester) async {
      final repository = _ChatRepository()..offline = true;
      await tester.pumpWidget(
        MaterialApp(
          home: DirectChatScreen(
            drafts: DirectChatDrafts(),
            currentUid: 'alice',
            currentName: 'Alice',
            peerUid: 'bob',
            peerName: 'Bob',
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Showing cached history'), findsOneWidget);
      expect(find.text('Earlier message'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Keep this draft');
      repository.offline = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      // The composer stays mounted during recovery.
      expect(find.text('Keep this draft'), findsOneWidget);
      expect(find.textContaining('Showing cached history'), findsNothing);
    },
  );

  testWidgets('opens canonical history and preserves a failed send draft', (
    tester,
  ) async {
    final repository = _ChatRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: DirectChatScreen(
          drafts: DirectChatDrafts(),
          currentUid: 'alice',
          currentName: 'Alice',
          peerUid: 'bob',
          peerName: 'Bob',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.openedPeer, 'bob');
    expect(repository.watchedId, 'dm_alice_bob');
    expect(repository.readCalls, greaterThanOrEqualTo(1));
    expect(find.text('Earlier message'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Draft');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(repository.sentText, 'Draft');
    expect(find.text('Draft'), findsOneWidget);
    expect(find.textContaining('Could not send message'), findsOneWidget);
    repository.failSend = false;
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(repository.sendCalls, 2);
    expect(repository.sentMessageIds.first, isNotEmpty);
    expect(repository.sentMessageIds[1], repository.sentMessageIds.first);
    expect(find.text('Draft'), findsNothing);
  });
}
