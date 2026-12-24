import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/notifications/data/models/app_notification_model.dart';

abstract class NotificationRemoteDataSource {
  Stream<List<AppNotificationModel>> watchNotifications({int limit = 25});
  Stream<int> watchUnreadCount();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
  Future<void> archiveNotification(String notificationId);
  Future<void> unarchiveNotification(String notificationId);
  Future<void> deleteNotification(String notificationId);
  Future<void> restoreNotification(String notificationId);
  Future<void> registerDeviceToken(String token, {required String platform});
  Future<void> removeDeviceToken(String token);
}

@LazySingleton(as: NotificationRemoteDataSource)
class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  NotificationRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get _uid => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _notificationsRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('notifications');

  CollectionReference<Map<String, dynamic>> _tokensRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('fcmTokens');

  @override
  Stream<List<AppNotificationModel>> watchNotifications({int limit = 25}) {
    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      return Stream.value(const []);
    }
    return _notificationsRef(uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(AppNotificationModel.fromFirestore)
              .where((n) => n.deletedAt == null)
              .toList(growable: false),
        );
  }

  @override
  Stream<int> watchUnreadCount() {
    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      return Stream.value(0);
    }
    return _notificationsRef(uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map(
          (snap) => snap.docs.where((doc) {
            final data = doc.data();
            return data['isArchived'] != true && data['deletedAt'] == null;
          }).length,
        );
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final uid = _uid;
    final cleanId = notificationId.trim();
    if (uid == null || uid.isEmpty || cleanId.isEmpty) return;

    await _notificationsRef(uid)
        .doc(cleanId)
        .update({'isRead': true, 'readAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> markAllAsRead() async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;

    final unreadSnap = await _notificationsRef(uid)
        .where('isRead', isEqualTo: false)
        .get();

    if (unreadSnap.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in unreadSnap.docs) {
      batch.update(doc.reference, {
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  @override
  Future<void> archiveNotification(String notificationId) async {
    final uid = _uid;
    final cleanId = notificationId.trim();
    if (uid == null || uid.isEmpty || cleanId.isEmpty) return;
    await _notificationsRef(uid).doc(cleanId).update({
      'isArchived': true,
      'archivedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> unarchiveNotification(String notificationId) async {
    final uid = _uid;
    final cleanId = notificationId.trim();
    if (uid == null || uid.isEmpty || cleanId.isEmpty) return;
    await _notificationsRef(uid)
        .doc(cleanId)
        .update({'isArchived': false, 'archivedAt': null});
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    final uid = _uid;
    final cleanId = notificationId.trim();
    if (uid == null || uid.isEmpty || cleanId.isEmpty) return;
    await _notificationsRef(uid)
        .doc(cleanId)
        .update({'deletedAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> restoreNotification(String notificationId) async {
    final uid = _uid;
    final cleanId = notificationId.trim();
    if (uid == null || uid.isEmpty || cleanId.isEmpty) return;
    await _notificationsRef(uid).doc(cleanId).update({'deletedAt': null});
  }

  @override
  Future<void> registerDeviceToken(
    String token, {
    required String platform,
  }) async {
    final uid = _uid;
    final cleanToken = token.trim();
    if (uid == null || uid.isEmpty || cleanToken.isEmpty) return;

    // hashCode is process-dependent and can collide. Base64URL encodes the
    // token losslessly, making the device document ID deterministic.
    final tokenId = base64Url
        .encode(utf8.encode(cleanToken))
        .replaceAll('=', '');
    await _tokensRef(uid).doc(tokenId).set({
      'token': cleanToken,
      'platform': platform,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> removeDeviceToken(String token) async {
    final uid = _uid;
    final cleanToken = token.trim();
    if (uid == null || uid.isEmpty || cleanToken.isEmpty) return;

    final tokenId = base64Url
        .encode(utf8.encode(cleanToken))
        .replaceAll('=', '');
    await _tokensRef(uid).doc(tokenId).delete();
  }
}
