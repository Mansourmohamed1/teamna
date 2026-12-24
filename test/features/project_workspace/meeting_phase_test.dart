import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

void main() {
  final start = DateTime.utc(2027, 2, 1, 16);
  WorkspaceMeetingModel meeting({
    DateTime? scheduledAt,
    MeetingStatus status = MeetingStatus.scheduled,
  }) => WorkspaceMeetingModel(
    id: 'm',
    projectId: 'p',
    title: 'Planning',
    scheduledAt: scheduledAt ?? start,
    durationMinutes: 60,
    organizerId: 'u',
    meetingUrl: 'https://meet.google.com/abc-defg-hij',
    status: status,
  );

  test('join window includes start and excludes end', () {
    final item = meeting();
    final before = start.subtract(const Duration(microseconds: 1));
    final during = start.add(const Duration(minutes: 15));
    final end = start.add(const Duration(hours: 1));
    expect(item.phaseAt(before), MeetingPhase.upcoming);
    expect(item.canJoinAt(before), isFalse);
    expect(item.phaseAt(start), MeetingPhase.live);
    expect(item.canJoinAt(start), isTrue);
    expect(item.canJoinAt(during), isTrue);
    expect(item.phaseAt(end), MeetingPhase.ended);
    expect(item.canJoinAt(end), isFalse);
    expect(item.canJoinAt(end.add(const Duration(minutes: 15))), isFalse);
  });

  test('rescheduling and cancellation override the original window', () {
    final later = meeting(scheduledAt: start.add(const Duration(hours: 2)));
    expect(later.phaseAt(start), MeetingPhase.upcoming);
    expect(later.canJoinAt(start), isFalse);
    expect(later.canJoinAt(start.add(const Duration(hours: 2))), isTrue);
    final cancelled = meeting(status: MeetingStatus.cancelled);
    expect(cancelled.phaseAt(start), MeetingPhase.cancelled);
    expect(cancelled.canJoinAt(start), isFalse);
    expect(meeting(status: MeetingStatus.completed).canJoinAt(start), isFalse);
  });
}
