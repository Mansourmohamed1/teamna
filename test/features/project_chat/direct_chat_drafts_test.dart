import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_chat/domain/direct_chat_drafts.dart';

void main() {
  test('keeps drafts separate and preserves edits made during sending', () {
    final drafts = DirectChatDrafts();
    drafts.save('first', 'original');
    drafts.save('second', 'other conversation');
    drafts.save('first', 'new draft');
    drafts.clearIfUnchanged('first', 'original');
    expect(drafts.read('first'), 'new draft');
    expect(drafts.read('second'), 'other conversation');
    drafts.clearIfUnchanged('first', 'new draft');
    expect(drafts.read('first'), isEmpty);
  });

  test('bounds retained drafts and ignores empty conversation IDs', () {
    final drafts = DirectChatDrafts(capacity: 2);
    drafts.save('', 'invalid');
    drafts.save('first', 'one');
    drafts.save('second', 'two');
    drafts.save('third', 'three');
    expect(drafts.read(''), isEmpty);
    expect(drafts.read('first'), isEmpty);
    expect(drafts.read('second'), 'two');
    expect(drafts.read('third'), 'three');
  });
}
