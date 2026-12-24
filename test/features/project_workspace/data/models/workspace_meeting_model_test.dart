import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

void main() {
  group('WorkspaceMeetingModel', () {
    test('reads the canonical Calendar event ID field', () {
      final meeting = WorkspaceMeetingModel.fromMap('meeting_1', {
        'projectId': 'project_1',
        'title': 'Sprint planning',
        'scheduledAt': Timestamp.fromDate(DateTime.utc(2027, 1, 10, 12)),
        'durationMinutes': 45,
        'organizerId': 'user_1',
        'calendarEventId': 't2mna1234567890abcdef1234567890abcdef12345678',
        'meetingUrl': 'https://meet.google.com/abc-defg-hij',
      });

      expect(
        meeting.calendarEventId,
        't2mna1234567890abcdef1234567890abcdef12345678',
      );
      expect(meeting.canJoinAt(DateTime.utc(2027, 1, 10, 12, 15)), isTrue);
    });

    test('supports the legacy Calendar event ID field', () {
      final meeting = WorkspaceMeetingModel.fromMap('meeting_2', {
        'projectId': 'project_1',
        'title': 'Review',
        'scheduledAt': Timestamp.fromDate(DateTime.utc(2027, 1, 11, 12)),
        'durationMinutes': 30,
        'organizerId': 'user_1',
        'googleCalendarEventId': 'legacy_event_id',
      });

      expect(meeting.calendarEventId, 'legacy_event_id');
      expect(meeting.meetingUrl, isEmpty);
      expect(meeting.isJoinable, isFalse);
    });
  });
}
