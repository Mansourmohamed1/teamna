import 'package:t2mna/features/notifications/data/services/push_outbox.dart';

/// Meeting events go through the same durable outbox as every other event, so a
/// failed call is retried instead of being lost.
class MeetingPushSender {
  MeetingPushSender._();
  static final MeetingPushSender instance = MeetingPushSender._();

  Future<void> notifyTeam({
    required String projectId,
    required String meetingId,
    required String eventType,
  }) {
    return PushOutbox.instance.enqueue(
      // Rescheduling must be a new event each time; create/cancel are one-off.
      eventType == 'meeting_rescheduled'
          ? '${eventType}_${meetingId}_${DateTime.now().millisecondsSinceEpoch}'
          : '${eventType}_$meetingId',
      {'eventType': eventType, 'projectId': projectId, 'meetingId': meetingId},
    );
  }
}
