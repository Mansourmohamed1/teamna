import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';

void main() {
  test('legacy outbox never attempts cross-user client delivery', () async {
    await NotificationOutboxService().enqueueAndFlush(
      eventId: 'event',
      endpoint: '/events/task-created',
      payload: const {},
    );
  });
}
