import 'package:injectable/injectable.dart';
import 'package:t2mna/features/notifications/data/services/push_outbox.dart';

/// Call-site facade used by repositories/datasources after a successful write.
///
/// The app never sends FCM itself: it asks the trusted Cloudflare Worker, which
/// re-reads Firestore, decides who must be notified and sends the push, so the
/// notification also arrives while the app is closed.
@lazySingleton
class NotificationOutboxService {
  static const _endpointToEvent = <String, String>{
    '/events/task-created': 'task_created',
    '/events/task-updated': 'task_updated',
    '/events/task-comment-created': 'task_comment_created',
    '/events/application-created': 'application_created',
    '/events/member-changed': 'member_role_changed',
    '/events/member-removed': 'member_removed',
    '/events/handoff-created': 'handoff_created',
    '/events/handoff-updated': 'handoff_updated',
  };

  /// `payload['eventType']` (when present) wins over the legacy [endpoint].
  Future<void> enqueueAndFlush({
    required String eventId,
    required String endpoint,
    required Map<String, dynamic> payload,
  }) async {
    final eventType =
        payload['eventType']?.toString() ?? _endpointToEvent[endpoint];
    final hasTarget = payload['projectId'] != null ||
        payload['applicationId'] != null;
    if (eventType == null || !hasTarget) return;
    await PushOutbox.instance.enqueue(eventId, {
      ...payload,
      'eventType': eventType,
    });
  }

  void startLifecycleListener() => PushOutbox.instance.startLifecycleListener();
  Future<void> flush() => PushOutbox.instance.flush();
  void dispose() {}
}
