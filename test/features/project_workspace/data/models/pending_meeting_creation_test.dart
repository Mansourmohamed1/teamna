import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/features/project_workspace/data/models/pending_meeting_creation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PendingMeetingCreationStore', () {
    late SharedPreferences preferences;
    late PendingMeetingCreationStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      store = PendingMeetingCreationStore(preferences);
    });

    test('keeps separate operations even when their payloads match', () async {
      final scheduledAt = DateTime.utc(2027, 1, 10, 12);
      final first = PendingMeetingCreation(
        meetingId: 'meeting_first',
        title: 'Planning',
        agenda: 'Sprint planning',
        scheduledAtUtc: scheduledAt,
        durationMinutes: 60,
        participantIds: const ['member_1'],
      );
      final second = PendingMeetingCreation(
        meetingId: 'meeting_second',
        title: 'Planning',
        agenda: 'Sprint planning',
        scheduledAtUtc: scheduledAt,
        durationMinutes: 60,
        participantIds: const ['member_2'],
      );

      await store.write('project', 'actor', first);
      await store.write('project', 'actor', second);

      final operations = store.readAll('project', 'actor');
      expect(operations, hasLength(2));
      expect(operations.map((item) => item.meetingId).toSet(), {
        'meeting_first',
        'meeting_second',
      });
      expect(
        operations.firstWhere((item) => item.meetingId == 'meeting_first')
            .participantIds,
        ['member_1'],
      );
    });

    test('clears only the requested operation', () async {
      final first = PendingMeetingCreation(
        meetingId: 'meeting_first',
        title: 'First',
        agenda: '',
        scheduledAtUtc: DateTime.utc(2027, 1, 10, 12),
        durationMinutes: 30,
      );
      final second = PendingMeetingCreation(
        meetingId: 'meeting_second',
        title: 'Second',
        agenda: '',
        scheduledAtUtc: DateTime.utc(2027, 1, 11, 12),
        durationMinutes: 30,
      );
      await store.write('project', 'actor', first);
      await store.write('project', 'actor', second);

      await store.clear('project', 'actor', first.meetingId);

      final remaining = store.readAll('project', 'actor');
      expect(remaining, hasLength(1));
      expect(remaining.single.meetingId, second.meetingId);
    });
  });
}
