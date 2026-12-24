import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_chat/domain/direct_conversation_helper.dart';

void main() {
  group('DirectConversationHelper', () {
    test('produces identical deterministic ID regardless of argument order', () {
      final id1 = DirectConversationHelper.deterministicId('user_b', 'user_a');
      final id2 = DirectConversationHelper.deterministicId('user_a', 'user_b');
      expect(id1, 'dm_user_a_user_b');
      expect(id1, id2);
    });

    test('prevents self-messaging and empty UIDs', () {
      expect(
        () => DirectConversationHelper.deterministicId('user_a', 'user_a'),
        throwsArgumentError,
      );
      expect(
        () => DirectConversationHelper.deterministicId('', 'user_b'),
        throwsArgumentError,
      );
    });
  });
}
