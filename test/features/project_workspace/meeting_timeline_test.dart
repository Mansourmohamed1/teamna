import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/meeting_timeline_builder.dart';

void main() {
  final start = DateTime.utc(2026, 1, 1, 16);
  WorkspaceMeetingModel meeting({
    DateTime? at,
    MeetingStatus status = MeetingStatus.scheduled,
  }) => WorkspaceMeetingModel(
    id: 'm',
    projectId: 'p',
    title: 'Meeting',
    scheduledAt: at ?? start,
    durationMinutes: 60,
    organizerId: 'u',
    status: status,
    meetingUrl: 'https://meet.google.com/abc-defg-hij',
  );

  testWidgets('timeline refreshes at start and on resume', (tester) async {
    var now = start.subtract(const Duration(seconds: 1));
    await tester.pumpWidget(
      MaterialApp(
        home: MeetingTimelineBuilder(
          meetings: [meeting()],
          clock: () => now,
          builder: (_, time) => Text(meeting().phaseAt(time).name),
        ),
      ),
    );
    expect(find.text('upcoming'), findsOneWidget);
    now = start;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('live'), findsOneWidget);
    now = start.add(const Duration(hours: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('ended'), findsOneWidget);
    expect(meeting().canJoinAt(now), isFalse);
  });

  testWidgets('rescheduling and cancellation update the timeline', (
    tester,
  ) async {
    final now = start;
    Widget view(WorkspaceMeetingModel value) => MaterialApp(
      home: MeetingTimelineBuilder(
        meetings: [value],
        clock: () => now,
        builder: (_, time) => Text(value.phaseAt(time).name),
      ),
    );
    await tester.pumpWidget(view(meeting()));
    expect(find.text('live'), findsOneWidget);
    await tester.pumpWidget(
      view(meeting(at: start.add(const Duration(hours: 2)))),
    );
    expect(find.text('upcoming'), findsOneWidget);
    await tester.pumpWidget(view(meeting(status: MeetingStatus.cancelled)));
    expect(find.text('cancelled'), findsOneWidget);
  });
}
