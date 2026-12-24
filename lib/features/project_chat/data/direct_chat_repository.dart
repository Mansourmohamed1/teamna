import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/direct_conversation.dart';
import '../domain/direct_conversation_helper.dart';

abstract interface class DirectChatRepository {
  Future<DirectConversation> getOrCreateConversation({
    required String currentUid,
    required String currentName,
    String? currentPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
  });

  Stream<List<DirectConversation>> watchUserConversations(String uid);

  Stream<List<DirectMessage>> watchMessages(
    String conversationId, {
    int limit = 50,
  });

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String peerUid,
    required String text,
    String? messageId,
  });

  Future<void> markRead(String conversationId, String uid);
}

class DirectChatRepositoryImpl implements DirectChatRepository {
  DirectChatRepositoryImpl(this.firestore);
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      firestore.collection('conversations');

  @override
  Future<DirectConversation> getOrCreateConversation({
    required String currentUid,
    required String currentName,
    String? currentPhoto,
    required String peerUid,
    required String peerName,
    String? peerPhoto,
  }) async {
    final id = DirectConversationHelper.deterministicId(currentUid, peerUid);
    final ref = _conversations.doc(id);
    final participants = [currentUid.trim(), peerUid.trim()]..sort();

    return firestore.runTransaction<DirectConversation>((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists && snap.data() != null) {
        final data = Map<String, dynamic>.from(snap.data()!);
        final names = Map<String, String>.from(
          (data['participantNames'] as Map?)?.map(
                (k, v) => MapEntry(k.toString(), (v ?? '').toString()),
              ) ??
              {},
        );
        final photos = Map<String, String>.from(
          (data['participantPhotos'] as Map?)?.map(
                (k, v) => MapEntry(k.toString(), (v ?? '').toString()),
              ) ??
              {},
        );
        var dirty = false;
        if (currentName.trim().isNotEmpty &&
            names[currentUid.trim()] != currentName.trim()) {
          names[currentUid.trim()] = currentName.trim();
          dirty = true;
        }
        if (currentPhoto != null &&
            currentPhoto.trim().isNotEmpty &&
            photos[currentUid.trim()] != currentPhoto.trim()) {
          photos[currentUid.trim()] = currentPhoto.trim();
          dirty = true;
        }
        if (dirty) {
          tx.update(ref, {
            'participantNames': names,
            'participantPhotos': photos,
          });
          data['participantNames'] = names;
          data['participantPhotos'] = photos;
        }
        return DirectConversation.fromMap(id, data);
      }

      final names = <String, String>{
        currentUid.trim(): currentName.trim(),
        peerUid.trim(): peerName.trim(),
      };
      final photos = <String, String>{
        if (currentPhoto != null && currentPhoto.trim().isNotEmpty)
          currentUid.trim(): currentPhoto.trim(),
        if (peerPhoto != null && peerPhoto.trim().isNotEmpty)
          peerUid.trim(): peerPhoto.trim(),
      };
      final payload = <String, dynamic>{
        'id': id,
        'type': 'direct',
        'participantIds': participants,
        'participantNames': names,
        'participantPhotos': photos,
        'lastMessage': '',
        'lastMessageSenderId': '',
        'unreadCounts': <String, int>{currentUid.trim(): 0, peerUid.trim(): 0},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      tx.set(ref, payload);
      return DirectConversation.fromMap(id, payload);
    });
  }

  @override
  Stream<List<DirectConversation>> watchUserConversations(String uid) {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return Stream.value(const []);
    return _conversations
        .where('participantIds', arrayContains: cleanUid)
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((d) => DirectConversation.fromMap(d.id, d.data()))
              .toList();
          items.sort((a, b) {
            final aTime = a.updatedAt ?? a.lastMessageAt;
            final bTime = b.updatedAt ?? b.lastMessageAt;
            if (aTime != null && bTime != null) return bTime.compareTo(aTime);
            if (aTime != null) return -1;
            if (bTime != null) return 1;
            return a.id.compareTo(b.id);
          });
          return items;
        });
  }

  @override
  Stream<List<DirectMessage>> watchMessages(
    String conversationId, {
    int limit = 50,
  }) => _conversations
      .doc(conversationId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => DirectMessage.fromMap(d.id, conversationId, d.data()))
            .toList(growable: false),
      );

  @override
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String peerUid,
    required String text,
    String? messageId,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 2000) {
      throw ArgumentError('Message must be 1 to 2000 characters.');
    }
    final cleanSender = senderId.trim();
    final cleanPeer = peerUid.trim();
    if (cleanSender.isEmpty || cleanPeer.isEmpty || cleanSender == cleanPeer) {
      throw ArgumentError('A direct message requires two distinct users.');
    }
    final convRef = _conversations.doc(conversationId);
    final messages = convRef.collection('messages');
    final msgRef = messageId == null || messageId.trim().isEmpty
        ? messages.doc()
        : messages.doc(messageId.trim());

    await firestore.runTransaction<void>((tx) async {
      final convSnap = await tx.get(convRef);
      final msgSnap = await tx.get(msgRef);
      if (msgSnap.exists) {
        final prior = msgSnap.data()!;
        if (prior['conversationId'] == conversationId &&
            prior['senderId'] == cleanSender &&
            prior['text'] == clean) {
          // The previous commit may have succeeded even though its response
          // was lost. Reusing the message ID must not increment unread again.
          return;
        }
        throw StateError('Message id is already used by another message.');
      }
      if (!convSnap.exists || convSnap.data() == null) {
        throw StateError('Conversation does not exist.');
      }
      final participants = (convSnap.data()!['participantIds'] as List? ?? [])
          .map((value) => value.toString())
          .toSet();
      if (participants.length != 2 ||
          !participants.contains(cleanSender) ||
          !participants.contains(cleanPeer)) {
        throw StateError('Conversation participants do not match the message.');
      }

      tx.set(msgRef, {
        'id': msgRef.id,
        'conversationId': conversationId,
        'senderId': cleanSender,
        'senderName': senderName.trim(),
        'text': clean,
        'messageType': 'text',
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(convRef, {
        'lastMessage': clean,
        'lastMessageSenderId': cleanSender,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'unreadCounts.$cleanPeer': FieldValue.increment(1),
      });
    });
  }

  @override
  Future<void> markRead(String conversationId, String uid) async {
    final cleanUid = uid.trim();
    if (conversationId.trim().isEmpty || cleanUid.isEmpty) return;
    await _conversations.doc(conversationId).set({
      'unreadCounts': {cleanUid: 0},
    }, SetOptions(merge: true));
    await _conversations
        .doc(conversationId)
        .collection('participants')
        .doc(cleanUid)
        .set({
          'unreadCount': 0,
          'lastReadAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }
}
