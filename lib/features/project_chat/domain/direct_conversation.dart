import 'package:cloud_firestore/cloud_firestore.dart';

class DirectConversation {
  const DirectConversation({
    required this.id,
    required this.participantIds,
    this.participantNames = const {},
    this.participantPhotos = const {},
    this.lastMessage = '',
    this.lastMessageSenderId = '',
    this.lastMessageAt,
    this.updatedAt,
    this.unreadCounts = const {},
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final Map<String, String> participantPhotos;
  final String lastMessage;
  final String lastMessageSenderId;
  final DateTime? lastMessageAt;
  final DateTime? updatedAt;
  final Map<String, int> unreadCounts;

  String otherUid(String myUid) => participantIds.firstWhere(
    (uid) => uid != myUid,
    orElse: () => myUid,
  );

  String otherName(String myUid) {
    final other = otherUid(myUid);
    final name = participantNames[other]?.trim() ?? '';
    return name.isEmpty ? 'Team member' : name;
  }

  String? otherPhoto(String myUid) {
    final other = otherUid(myUid);
    final url = participantPhotos[other]?.trim() ?? '';
    return url.isEmpty ? null : url;
  }

  int unreadFor(String uid) => unreadCounts[uid] ?? 0;

  factory DirectConversation.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parseTime(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is DateTime) return raw;
      if (raw is String) return DateTime.tryParse(raw);
      return null;
    }

    Map<String, String> parseStringMap(dynamic raw) {
      if (raw is Map) {
        return raw.map(
          (k, v) => MapEntry(k.toString(), (v ?? '').toString()),
        );
      }
      return const {};
    }

    Map<String, int> parseIntMap(dynamic raw) {
      if (raw is Map) {
        return raw.map(
          (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
        );
      }
      return const {};
    }

    return DirectConversation(
      id: id,
      participantIds: (data['participantIds'] as List?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false) ??
          const [],
      participantNames: parseStringMap(data['participantNames']),
      participantPhotos: parseStringMap(data['participantPhotos']),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      lastMessageSenderId: (data['lastMessageSenderId'] ?? '').toString(),
      lastMessageAt: parseTime(data['lastMessageAt']),
      updatedAt: parseTime(data['updatedAt']),
      unreadCounts: parseIntMap(data['unreadCounts']),
    );
  }
}

class DirectMessage {
  const DirectMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;

  factory DirectMessage.fromMap(
    String id,
    String conversationId,
    Map<String, dynamic> data,
  ) {
    final raw = data['createdAt'];
    DateTime created;
    if (raw is Timestamp) {
      created = raw.toDate();
    } else if (raw is DateTime) {
      created = raw;
    } else {
      created = DateTime.now();
    }
    return DirectMessage(
      id: id,
      conversationId: conversationId,
      senderId: (data['senderId'] ?? '').toString(),
      senderName: (data['senderName'] ?? '').toString(),
      text: (data['text'] ?? '').toString(),
      createdAt: created,
    );
  }
}
