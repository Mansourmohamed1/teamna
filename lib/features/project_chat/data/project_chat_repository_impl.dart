import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/project_chat_message.dart';
import '../domain/project_chat_repository.dart';

class ProjectChatRepositoryImpl implements ProjectChatRepository {
  ProjectChatRepositoryImpl(this.firestore);
  final FirebaseFirestore firestore;
  final Map<String, QueryDocumentSnapshot<Map<String, dynamic>>> _cursors = {};
  CollectionReference<Map<String, dynamic>> _messages(String id) =>
      firestore.collection('projects').doc(id).collection('messages');
  CollectionReference<Map<String, dynamic>> _reads(String id) =>
      firestore.collection('projects').doc(id).collection('chatReads');

  @override
  Stream<List<ProjectChatMessage>> watchLatest(String projectId) =>
      _messages(projectId)
          .orderBy('createdAt', descending: true)
          .limit(30)
          .snapshots()
          .map((s) {
            if (s.docs.isNotEmpty) _cursors[projectId] = s.docs.last;
            return s.docs
                .map((d) => ProjectChatMessage.fromMap(d.id, d.data()))
                .toList();
          });

  @override
  Future<List<ProjectChatMessage>> loadOlder(String projectId) async {
    final cursor = _cursors[projectId];
    if (cursor == null) return [];
    final page = await _messages(projectId)
        .orderBy('createdAt', descending: true)
        .startAfterDocument(cursor)
        .limit(30)
        .get();
    if (page.docs.isNotEmpty) _cursors[projectId] = page.docs.last;
    return page.docs
        .map((d) => ProjectChatMessage.fromMap(d.id, d.data()))
        .toList();
  }

  @override
  Future<void> send({
    required String projectId,
    required String senderId,
    required String senderName,
    String? photoUrl,
    required String text,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 2000)
      throw ArgumentError('Message must be 1 to 2000 characters.');
    final ref = _messages(projectId).doc();
    await ref.set({
      'id': ref.id,
      'projectId': projectId,
      'senderId': senderId,
      'senderName': senderName,
      'senderPhotoUrl': photoUrl,
      'text': clean,
      'type': 'text',
      'createdAt': FieldValue.serverTimestamp(),
      'deleted': false,
      'deletedAt': null,
      'replyToId': null,
    });
  }

  @override
  Future<void> deleteMessage({
    required String projectId,
    required String messageId,
  }) => _messages(projectId).doc(messageId).update({
    'deleted': true,
    'deletedAt': FieldValue.serverTimestamp(),
    'text': '',
  });

  @override
  Stream<DateTime?> watchLastRead(String projectId, String uid) =>
      _reads(projectId)
          .doc(uid)
          .snapshots()
          .map((s) => (s.data()?['lastReadAt'] as Timestamp?)?.toDate());

  @override
  Future<void> markRead(String projectId, String uid) => _reads(projectId)
      .doc(uid)
      .set({
        'lastReadAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Stream<ProjectChatMessage?> watchLatestMessage(String projectId) =>
      _messages(projectId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots()
          .map(
            (s) => s.docs.isEmpty
                ? null
                : ProjectChatMessage.fromMap(
                    s.docs.first.id,
                    s.docs.first.data(),
                  ),
          );
}
