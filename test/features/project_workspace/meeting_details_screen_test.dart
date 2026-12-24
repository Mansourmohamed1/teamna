import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/meeting_details_screen.dart';

void main() {
  testWidgets('meeting details shows both local start and end times', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final meeting = WorkspaceMeetingModel(
      id: 'meeting-1',
      projectId: 'project-1',
      title: 'Planning',
      scheduledAt: DateTime.utc(2030, 5, 1, 16),
      durationMinutes: 90,
      organizerId: 'leader-1',
      meetingUrl: 'https://meet.google.com/abc-defg-hij',
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) =>
            MaterialApp(home: MeetingDetailsScreen(meeting: meeting)),
      ),
    );
    await tester.pumpAndSettle();

    final schedule = tester.widget<Text>(
      find.byWidgetPredicate(
        (widget) => widget is Text && widget.data?.contains(' – ') == true,
      ),
    );
    final localizations = MaterialLocalizations.of(
      tester.element(find.byType(Scaffold)),
    );
    final startLabel = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(meeting.scheduledAt.toLocal()),
    );
    final endLabel = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(meeting.endsAt.toLocal()),
    );
    expect(schedule.data, contains(startLabel));
    expect(schedule.data, contains(endLabel));
  });
}
