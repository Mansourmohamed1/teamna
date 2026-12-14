import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/features/notifications/data/services/push_notification_service.dart';

/// Generates local alerts from Firestore changes while T2MNA is running.
/// It never writes notifications for another user and cannot deliver alerts
/// after the app is terminated.
class FirestoreNotificationListenerService {
  FirestoreNotificationListenerService(
    this._push, {
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final PushNotificationService _push;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Map<String, Map<String, dynamic>> _taskState = {};
  final Map<String, Map<String, dynamic>> _membershipState = {};
  final Set<String> _projectIds = {};
  final Set<String> _commentListeners = {};
  final Set<String> _activityListeners = {};
  StreamSubscription<User?>? _authSubscription;
  AppLifecycleListener? _lifecycle;
  String? _uid;
  bool _projectsBaselineReady = false;
  bool _starting = false;
  static const _processedKey = 't2mna_local_notification_events_v1';

  void start() {
    _lifecycle ??= AppLifecycleListener(onResume: _restartForCurrentUser);
    _authSubscription ??= _auth.authStateChanges().listen((user) {
      if (user?.uid == _uid) return;
      unawaited(_switchUser(user?.uid));
    });
    unawaited(_switchUser(_auth.currentUser?.uid));
  }

  Future<void> _restartForCurrentUser() async {
    // Active Firestore streams reconnect themselves. Recreating them here
    // would turn reconnect changes into a new baseline and lose local alerts.
    if (_uid != null && !_starting && _subscriptions.isEmpty) {
      await _switchUser(_uid, force: true);
    }
  }

  Future<void> _switchUser(String? uid, {bool force = false}) async {
    if (!force && uid == _uid) return;
    _starting = true;
    await _cancelProjectSubscriptions();
    _uid = uid;
    _projectsBaselineReady = false;
    _projectIds.clear();
    _taskState.clear();
    _membershipState.clear();
    _commentListeners.clear();
    _activityListeners.clear();
    if (uid == null || uid.isEmpty) {
      _starting = false;
      return;
    }
    // Membership documents contain userId in the actual project write flow.
    final sub = _firestore
        .collectionGroup('members')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .listen(
          (snapshot) => _onMembershipSnapshot(snapshot, uid),
          onError: (Object error) =>
              debugPrint('Notification membership listener failed: $error'),
        );
    _subscriptions.add(sub);
    _listenCollection(
      _firestore
          .collection('applications')
          .where('applicantId', isEqualTo: uid),
      (change, initial) {
        if (initial ||
            change.type != DocumentChangeType.modified ||
            change.doc.data() == null) {
          return;
        }
        final data = change.doc.data()!;
        final status = '${data['status'] ?? ''}';
        if (status == 'accepted' || status == 'rejected') {
          _emit(
            'application_${status}_${change.doc.id}_${data['reviewedAt']}',
            'application_$status',
            '',
            '${data['projectId'] ?? ''}',
            status == 'accepted'
                ? 'Application accepted'
                : 'Application update',
            status == 'accepted'
                ? 'Your application was accepted.'
                : 'Your application was not accepted.',
            'application_details',
            applicationId: change.doc.id,
          );
        }
      },
    );
    _starting = false;
  }

  void _onMembershipSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
    String uid,
  ) {
    final initial = !_projectsBaselineReady;
    _projectsBaselineReady = true;
    for (final change in snapshot.docChanges) {
      final projectId = change.doc.reference.parent.parent?.id;
      if (projectId == null || projectId.isEmpty) continue;
      if (change.type == DocumentChangeType.removed) {
        _projectIds.remove(projectId);
        final previous = _membershipState.remove(projectId);
        if (!initial && previous != null) {
          unawaited(
            _emit(
              'member_removed_${projectId}_$uid',
              'member_removed',
              '',
              projectId,
              'Project membership removed',
              'You no longer have access to this project.',
              'notifications',
            ),
          );
        }
        continue;
      }
      final data = change.doc.data();
      if (data == null) {
        continue;
      }
      final previous = _membershipState[projectId];
      _membershipState[projectId] = data;
      if (_projectIds.add(projectId)) _listenToProject(projectId, uid);
      if (!initial && change.type == DocumentChangeType.added) {
        unawaited(
          _emit(
            'member_added_${projectId}_$uid',
            'member_added',
            '',
            projectId,
            'You joined a project',
            'You were added to a project workspace.',
            'project_workspace',
          ),
        );
      }
      if (!initial && change.type == DocumentChangeType.modified) {
        final roleChanged =
            previous?['leadershipRole'] != data['leadershipRole'];
        final permissionsChanged =
            jsonEncode(previous?['permissions'] ?? const {}) !=
            jsonEncode(data['permissions'] ?? const {});
        if (roleChanged || permissionsChanged) {
          unawaited(
            _emit(
              'member_role_changed_${projectId}_${data['updatedAt']}',
              'member_role_changed',
              '',
              projectId,
              'Your project role changed',
              'Your project permissions were updated.',
              'project_workspace',
            ),
          );
        }
      }
    }
  }

  void _listenToProject(String projectId, String uid) {
    _listenCollection(
      _firestore.collection('projects').doc(projectId).collection('tasks'),
      (change, initial) {
        final data = change.doc.data();
        if (data == null || initial) {
          if (data != null) {
            _taskState['$projectId/${change.doc.id}'] = data;
            _listenToComments(projectId, change.doc.id, uid);
            _listenToTaskActivity(projectId, change.doc.id, uid);
          }
          return;
        }
        _listenToComments(projectId, change.doc.id, uid);
        _listenToTaskActivity(projectId, change.doc.id, uid);
        final key = '$projectId/${change.doc.id}';
        _taskState[key] = data;
        final assignee = '${data['assigneeId'] ?? ''}';
        final reporter = '${data['reporterId'] ?? ''}';
        if (change.type == DocumentChangeType.added &&
            assignee == uid &&
            reporter != uid) {
          _emit(
            'task_created_${change.doc.id}',
            'task_created',
            reporter,
            projectId,
            'New task assigned',
            '${data['title'] ?? 'A task'} was assigned to you.',
            'task_board',
            relatedId: change.doc.id,
          );
        }
      },
    );
    _listenCollection(
      _firestore.collection('projects').doc(projectId).collection('handoffs'),
      (change, initial) {
        if (initial) return;
        final data = change.doc.data();
        if (data == null) return;
        final receiver = '${data['receiverId'] ?? ''}',
            initiator = '${data['initiatorId'] ?? ''}';
        if (receiver == uid && initiator != uid) {
          _emit(
            '${change.type == DocumentChangeType.added ? 'handoff_created' : 'handoff_updated'}_${change.doc.id}_${data['updatedAt']}',
            change.type == DocumentChangeType.added
                ? 'handoff_created'
                : 'handoff_updated',
            initiator,
            projectId,
            change.type == DocumentChangeType.added
                ? 'New handoff'
                : 'Handoff updated',
            '${data['title'] ?? 'A handoff'} needs your attention.',
            'project_workspace',
            relatedId: change.doc.id,
          );
        }
      },
    );
    _listenCollection(
      _firestore
          .collection('applications')
          .where('projectId', isEqualTo: projectId),
      (change, initial) {
        if (initial || change.doc.data() == null) return;
        final data = change.doc.data()!;
        final applicant = '${data['applicantId'] ?? ''}';
        _firestore.collection('projects').doc(projectId).get().then((project) {
          if (project.data()?['createdByUserId'] == uid &&
              change.type == DocumentChangeType.added &&
              applicant != uid) {
            _emit(
              'application_created_${change.doc.id}',
              'application_created',
              applicant,
              projectId,
              'New application',
              'A developer applied to your project.',
              'project_applications',
              applicationId: change.doc.id,
            );
          }
        });
      },
    );
  }

  void _listenToTaskActivity(String projectId, String taskId, String uid) {
    final key = '$projectId/$taskId';
    if (!_activityListeners.add(key)) return;
    _listenCollection(
      _firestore
          .collection('projects')
          .doc(projectId)
          .collection('tasks')
          .doc(taskId)
          .collection('activity'),
      (change, initial) {
        if (initial || change.type != DocumentChangeType.added) return;
        final activity = change.doc.data();
        if (activity == null) return;
        final actor = '${activity['actorId'] ?? ''}';
        final details = Map<String, dynamic>.from(
          activity['details'] as Map? ?? const {},
        );
        final task = _taskState[key] ?? const <String, dynamic>{};
        final recipient = activity['type'] == 'assignee_changed'
            ? '${details['to'] ?? ''}'
            : '${task['assigneeId'] ?? ''}';
        if (recipient != uid || actor == uid) return;
        final type = switch ('${activity['type'] ?? ''}') {
          'assignee_changed' => 'task_assigned',
          'status_changed' => 'task_status_changed',
          'task_completed' => 'task_completed',
          'task_updated' => 'task_updated',
          _ => 'task_updated',
        };
        _emit(
          '${type}_${change.doc.id}',
          type,
          actor,
          projectId,
          type == 'task_assigned' ? 'Task assigned' : 'Task updated',
          '${task['title'] ?? 'A task'} was updated.',
          'task_board',
          relatedId: taskId,
        );
      },
    );
  }

  void _listenToComments(String projectId, String taskId, String uid) {
    final key = '$projectId/$taskId';
    if (!_commentListeners.add(key)) return;
    _listenCollection(
      _firestore
          .collection('projects')
          .doc(projectId)
          .collection('tasks')
          .doc(taskId)
          .collection('comments'),
      (change, initial) {
        if (initial || change.type != DocumentChangeType.added) return;
        final data = change.doc.data();
        final task = _taskState[key];
        final author = '${data?['authorId'] ?? ''}';
        if (task?['assigneeId'] == uid && author != uid) {
          _emit(
            'task_comment_created_${change.doc.id}',
            'task_comment_created',
            author,
            projectId,
            'New task comment',
            'A comment was added to ${task?['title'] ?? 'a task'}.',
            'task_board',
            relatedId: taskId,
          );
        }
      },
    );
  }

  void _listenCollection(
    Query<Map<String, dynamic>> query,
    void Function(DocumentChange<Map<String, dynamic>>, bool) onChange,
  ) {
    var baseline = true;
    final sub = query.snapshots().listen((snapshot) {
      for (final change in snapshot.docChanges) {
        onChange(change, baseline);
      }
      baseline = false;
    }, onError: (Object e) => debugPrint('Notification listener failed: $e'));
    _subscriptions.add(sub);
  }

  Future<void> _emit(
    String eventId,
    String type,
    String actorUid,
    String projectId,
    String title,
    String body,
    String navigationTarget, {
    String? relatedId,
    String? applicationId,
  }) async {
    if (_uid == null || actorUid == _uid || projectId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_processedKey) ?? '[]';
    final processed = <String>{...List<String>.from(jsonDecode(raw) as List)};
    if (processed.contains(eventId)) return;
    final payload = {
      'notificationId': eventId,
      'type': type,
      'projectId': projectId,
      'navigationTarget': navigationTarget,
      if (relatedId != null) 'relatedEntityId': relatedId,
      if (applicationId != null) 'applicationId': applicationId,
    };
    await _push.showLocalNotification(
      eventId: eventId,
      title: title,
      body: body,
      payload: payload,
    );
    // Local listener alerts need an explicit, self-owned history record. A
    // system notification alone is not a Firestore notification document.
    await _persistNotificationHistory(
      eventId: eventId,
      type: type,
      actorUid: actorUid,
      projectId: projectId,
      title: title,
      body: body,
      navigationTarget: navigationTarget,
      relatedId: relatedId,
      applicationId: applicationId,
    );
    processed.add(eventId);
    while (processed.length > 250) {
      processed.remove(processed.first);
    }
    await prefs.setString(_processedKey, jsonEncode(processed.toList()));
  }

  Future<void> _persistNotificationHistory({
    required String eventId,
    required String type,
    required String actorUid,
    required String projectId,
    required String title,
    required String body,
    required String navigationTarget,
    String? relatedId,
    String? applicationId,
  }) async {
    final uid = _uid;
    if (uid == null || uid.isEmpty) return;
    final ref = _firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc(eventId);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      if (existing.exists) return;
      final category = switch (type) {
        'task_created' ||
        'task_assigned' ||
        'task_updated' ||
        'task_status_changed' ||
        'task_completed' ||
        'task_comment_created' => 'tasks',
        'member_added' || 'member_removed' || 'member_role_changed' => 'team',
        _ => 'projects',
      };
      final isTask = navigationTarget == 'task_board';
      final isHandoff = type.startsWith('handoff_');
      transaction.set(ref, {
        'id': eventId,
        'eventId': eventId,
        'recipientId': uid,
        'type': type,
        'category': category,
        'title': title,
        'body': body,
        'projectId': projectId,
        if (actorUid.isNotEmpty) 'actorId': actorUid,
        if (applicationId != null && applicationId.isNotEmpty)
          'applicationId': applicationId,
        if (relatedId != null && relatedId.isNotEmpty) ...{
          'relatedEntityId': relatedId,
          'relatedEntityType': isTask
              ? 'task'
              : isHandoff
              ? 'handoff'
              : 'project',
          if (isTask) 'taskId': relatedId,
          if (isHandoff) 'handoffId': relatedId,
        },
        'navigationTarget': navigationTarget,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> _cancelProjectSubscriptions() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
  }

  Future<void> dispose() async {
    await _cancelProjectSubscriptions();
    await _authSubscription?.cancel();
    _lifecycle?.dispose();
  }
}
