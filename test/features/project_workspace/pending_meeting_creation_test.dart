import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/features/project_workspace/data/models/pending_meeting_creation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'pending create survives store recreation and keeps request identity',
    () async {
      SharedPreferences.setMockInitialValues({});
      var prefs = await SharedPreferences.getInstance();
      final firstStore = PendingMeetingCreationStore(prefs);
      final operation = PendingMeetingCreation(
        meetingId: 'mtg_durable_1',
        title: 'Sprint planning',
        agenda: 'Plan the sprint',
        scheduledAtUtc: DateTime.utc(2030, 1, 1, 12),
        durationMinutes: 45,
      );
      await firstStore.write('project', 'actor', operation);

      // Reacquiring preferences models a new screen/process reading persisted data.
      prefs = await SharedPreferences.getInstance();
      final restored = PendingMeetingCreationStore(prefs)
          .readAll('project', 'actor')
          .firstOrNull;
      expect(restored?.meetingId, operation.meetingId);
      expect(
        restored?.hasSamePayload(
          title: operation.title,
          agenda: operation.agenda,
          scheduledAtUtc: operation.scheduledAtUtc,
          durationMinutes: operation.durationMinutes,
        ),
        isTrue,
      );
      expect(
        restored?.hasSamePayload(
          title: operation.title,
          agenda: 'changed',
          scheduledAtUtc: operation.scheduledAtUtc,
          durationMinutes: operation.durationMinutes,
        ),
        isFalse,
      );

      await PendingMeetingCreationStore(prefs)
          .clear('project', 'actor', operation.meetingId);
      expect(
        PendingMeetingCreationStore(prefs).readAll('project', 'actor'),
        isEmpty,
      );
    },
  );

  test('different pending meetings keep separate retry identities', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = PendingMeetingCreationStore(prefs);
    final first = PendingMeetingCreation(
      meetingId: 'mtg_first',
      title: 'Planning',
      agenda: 'Sprint 1',
      scheduledAtUtc: DateTime.utc(2030, 2, 1, 12),
      durationMinutes: 30,
    );
    final second = PendingMeetingCreation(
      meetingId: 'mtg_second',
      title: 'Review',
      agenda: 'Sprint 1',
      scheduledAtUtc: DateTime.utc(2030, 2, 2, 12),
      durationMinutes: 45,
    );
    await store.write('project', 'actor', first);
    await store.write('project', 'actor', second);

    bool matches(PendingMeetingCreation item, String title, DateTime time) =>
        item.hasSamePayload(
          title: title,
          agenda: 'Sprint 1',
          scheduledAtUtc: time,
          durationMinutes: 45,
        );
    expect(
      store
          .readAll('project', 'actor')
          .where((item) => matches(item, 'Review', second.scheduledAtUtc))
          .single
          .meetingId,
      second.meetingId,
    );
    expect(store.readAll('other', 'actor'), isEmpty);
    await store.clear('project', 'actor', first.meetingId);
    expect(
      store.readAll('project', 'actor').single.meetingId,
      second.meetingId,
    );
  });
}
