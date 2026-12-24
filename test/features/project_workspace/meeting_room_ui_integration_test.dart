import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

void main() {
  test('only active meetings with Google Meet links are joinable', () {
    WorkspaceMeetingModel meeting(String url, MeetingStatus status) =>
        WorkspaceMeetingModel(
          id: 'm1',
          projectId: 'p1',
          title: 'Planning',
          scheduledAt: DateTime.utc(2030),
          durationMinutes: 30,
          organizerId: 'u1',
          meetingUrl: url,
          status: status,
        );
    expect(
      meeting(
        'https://meet.google.com/abc-defg-hij',
        MeetingStatus.scheduled,
      ).canJoinAt(DateTime.utc(2030, 1, 1, 0, 15)),
      isTrue,
    );
    expect(
      meeting(
        'https://meet.google.com/abc-defg-hij',
        MeetingStatus.cancelled,
      ).isJoinable,
      isFalse,
    );
    expect(
      meeting('https://example.com/abc', MeetingStatus.scheduled).isJoinable,
      isFalse,
    );
  });
}

// import 'dart:async';

// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:t2mna/core/theme/app_theme.dart';
// import 'package:t2mna/features/project_workspace/data/datasources/meeting_room_remote_datasource.dart';
// import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
// import 'package:t2mna/features/project_workspace/presentation/cubit/meeting_room_cubit.dart';
// import 'package:t2mna/features/project_workspace/presentation/screens/meeting_room_screen.dart';

// class _FakeMeetingRoomDataSource implements MeetingRoomRemoteDataSource {
//   final _controller = StreamController<List<WorkspaceMeetingModel>>.broadcast();
//   String? lastWatchedProjectId;
//   String? lastUpdatedStatus;

//   void emitMeetings(List<WorkspaceMeetingModel> items) {
//     _controller.add(items);
//   }

//   void emitError(Object error) {
//     _controller.addError(error);
//   }

//   @override
//   Stream<List<WorkspaceMeetingModel>> watchMeetings(String projectId) {
//     lastWatchedProjectId = projectId;
//     return _controller.stream;
//   }

//   @override
//   Future<String> createMeeting({
//     required String projectId,
//     required String actorId,
//     required String title,
//     String agenda = '',
//     required DateTime scheduledAt,
//     required int durationMinutes,
//     MeetingType meetingType = MeetingType.general,
//     String meetingUrl = '',
//     List<String> participantIds = const [],
//   }) async {
//     return 'm_new';
//   }

//   @override
//   Future<void> updateMeetingParticipants({
//     required String projectId,
//     required String meetingId,
//     required String actorId,
//     required List<String> participantIds,
//   }) async {}

//   @override
//   Future<void> updateMeetingStatus({
//     required String projectId,
//     required String meetingId,
//     required String actorId,
//     required MeetingStatus nextStatus,
//   }) async {
//     lastUpdatedStatus = nextStatus.name;
//   }

//   void dispose() {
//     _controller.close();
//   }
// }

// Widget _wrapWithScreenUtil(Widget child) {
//   return ScreenUtilInit(
//     designSize: const Size(390, 844),
//     builder: (context, _) => MaterialApp(theme: AppTheme.light, home: child),
//   );
// }

// void main() {
//   testWidgets(
//     'MeetingRoomScreen shows error state with Retry and recovers on stream update',
//     (tester) async {
//       final ds = _FakeMeetingRoomDataSource();
//       final cubit = MeetingRoomCubit(ds)..watchMeetings('proj_1');

//       await tester.pumpWidget(
//         _wrapWithScreenUtil(
//           BlocProvider.value(
//             value: cubit,
//             child: const MeetingRoomScreen(
//               projectId: 'proj_1',
//               actorId: 'leader_1',
//             ),
//           ),
//         ),
//       );

//       expect(ds.lastWatchedProjectId, 'proj_1');
//       expect(find.byType(CircularProgressIndicator), findsOneWidget);

//       ds.emitError(Exception('Network error'));
//       await tester.pumpAndSettle();

//       expect(find.text('Could Not Load Meetings'), findsOneWidget);
//       expect(find.text('Retry'), findsOneWidget);

//       await tester.ensureVisible(find.text('Retry'));
//       await tester.tap(find.text('Retry'));
//       await tester.pump();

//       ds.emitMeetings(const []);
//       await tester.pumpAndSettle();

//       expect(find.text('No Meetings Scheduled'), findsOneWidget);

//       await cubit.close();
//       ds.dispose();
//     },
//   );

//   testWidgets(
//     'MeetingRoomScreen shows organizer controls only to organizer and confirms Complete',
//     (tester) async {
//       final ds = _FakeMeetingRoomDataSource();
//       final cubit = MeetingRoomCubit(ds)..watchMeetings('proj_1');

//       final meeting = WorkspaceMeetingModel(
//         id: 'm1',
//         projectId: 'proj_1',
//         title: 'Sprint Standup',
//         agenda: 'Daily sync',
//         scheduledAt: DateTime.now().add(const Duration(hours: 2)),
//         durationMinutes: 30,
//         organizerId: 'leader_1',
//         status: MeetingStatus.scheduled,
//       );

//       // Member view: no Start/Complete/Cancel
//       await tester.pumpWidget(
//         _wrapWithScreenUtil(
//           BlocProvider.value(
//             value: cubit,
//             child: const MeetingRoomScreen(
//               projectId: 'proj_1',
//               actorId: 'member_1',
//             ),
//           ),
//         ),
//       );
//       ds.emitMeetings([meeting]);
//       await tester.pumpAndSettle();

//       expect(find.text('Sprint Standup'), findsOneWidget);
//       expect(find.text('Start'), findsNothing);
//       expect(find.text('Complete'), findsNothing);
//       expect(find.text('Cancel'), findsNothing);

//       // Organizer view: sees Start/Complete/Cancel and confirmation dialog
//       await tester.pumpWidget(
//         _wrapWithScreenUtil(
//           BlocProvider.value(
//             value: cubit,
//             child: const MeetingRoomScreen(
//               projectId: 'proj_1',
//               actorId: 'leader_1',
//             ),
//           ),
//         ),
//       );
//       await tester.pumpAndSettle();

//       expect(find.widgetWithText(OutlinedButton, 'Start'), findsWidgets);
//       expect(find.widgetWithText(OutlinedButton, 'Complete'), findsWidgets);
//       expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsWidgets);

//       final completeButton = find.widgetWithText(OutlinedButton, 'Complete').first;
//       await tester.ensureVisible(completeButton);
//       await tester.pumpAndSettle();
//       await tester.tap(completeButton);
//       await tester.pumpAndSettle();

//       expect(find.text('Complete Meeting?'), findsOneWidget);
//       await tester.tap(find.text('Confirm'));
//       await tester.pumpAndSettle();

//       expect(ds.lastUpdatedStatus, 'completed');

//       // Primary leader who is NOT the organizer can still manage the meeting
//       await tester.pumpWidget(
//         _wrapWithScreenUtil(
//           BlocProvider.value(
//             value: cubit,
//             child: const MeetingRoomScreen(
//               projectId: 'proj_1',
//               actorId: 'primary_leader_99',
//               isPrimaryLeader: true,
//             ),
//           ),
//         ),
//       );
//       await tester.pumpAndSettle();

//       expect(find.widgetWithText(OutlinedButton, 'Start'), findsWidgets);
//       expect(find.widgetWithText(OutlinedButton, 'Complete'), findsWidgets);
//       expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsWidgets);

//       await cubit.close();
//       ds.dispose();
//     },
//   );
// }
