/// Keeps drafts while navigating between conversations during this app session.
class DirectChatDrafts {
  DirectChatDrafts({this.capacity = 50}) : assert(capacity > 0);

  final int capacity;
  final _drafts = <String, String>{};

  String read(String conversationId) => _drafts[conversationId] ?? '';

  void save(String conversationId, String text) {
    if (conversationId.isEmpty) return;
    _drafts.remove(conversationId);
    if (text.isEmpty) return;
    _drafts[conversationId] = text;
    while (_drafts.length > capacity) {
      _drafts.remove(_drafts.keys.first);
    }
  }

  void clearIfUnchanged(String conversationId, String sentDraft) {
    if (_drafts[conversationId] == sentDraft) {
      _drafts.remove(conversationId);
    }
  }
}
