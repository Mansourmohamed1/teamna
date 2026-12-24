import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_chat/domain/direct_conversation.dart';
import 'package:t2mna/features/project_chat/domain/direct_conversation_helper.dart';

void main() {
  group('DirectConversation', () {
    test('parses participant metadata, unread counts, and resolves peer info', () {
      final id = DirectConversationHelper.deterministicId('u1', 'u2');
      final conv = DirectConversation.fromMap(id, {
        'participantIds': ['u1', 'u2'],
        'participantNames': {'u1': 'Ali', 'u2': 'Sara'},
        'participantPhotos': {'u2': 'https://example.com/sara.png'},
        'lastMessage': 'Hey!',
        'lastMessageSenderId': 'u2',
        'unreadCounts': {'u1': 2, 'u2': 0},
      });

      expect(conv.id, 'dm_u1_u2');
      expect(conv.otherUid('u1'), 'u2');
      expect(conv.otherName('u1'), 'Sara');
      expect(conv.otherPhoto('u1'), 'https://example.com/sara.png');
      expect(conv.unreadFor('u1'), 2);
      expect(conv.unreadFor('u2'), 0);
    });
  });

  group('DirectMessage', () {
    test('parses message fields safely', () {
      final msg = DirectMessage.fromMap('m1', 'dm_u1_u2', {
        'senderId': 'u2',
        'senderName': 'Sara',
        'text': 'Hello team',
        'createdAt': DateTime(2026, 12, 22, 10, 30),
      });
      expect(msg.id, 'm1');
      expect(msg.conversationId, 'dm_u1_u2');
      expect(msg.senderId, 'u2');
      expect(msg.text, 'Hello team');
    });
  });
}
