import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

void main() {
  test('meeting transitions preserve terminal states', () {
    expect(
      WorkspaceMeetingModel.isValidTransition(
        MeetingStatus.scheduled,
        MeetingStatus.cancelled,
      ),
      isTrue,
    );
    expect(
      WorkspaceMeetingModel.isValidTransition(
        MeetingStatus.ongoing,
        MeetingStatus.completed,
      ),
      isTrue,
    );
    expect(
      WorkspaceMeetingModel.isValidTransition(
        MeetingStatus.cancelled,
        MeetingStatus.ongoing,
      ),
      isFalse,
    );
    expect(
      WorkspaceMeetingModel.isValidTransition(
        MeetingStatus.completed,
        MeetingStatus.scheduled,
      ),
      isFalse,
    );
  });
}

// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:t2mna/core/theme/app_theme.dart';
// import 'package:t2mna/features/project_workspace/data/datasources/meeting_room_remote_datasource.dart';
// import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';
// import 'package:t2mna/features/project_workspace/presentation/cubit/meeting_room_cubit.dart';
// import 'package:t2mna/features/project_workspace/presentation/screens/meeting_room_screen.dart';

// class _FakeMeetingDataSource implements MeetingRoomRemoteDataSource {
//   String? lastCreatedTitle;
//   MeetingStatus? lastStatus;

//   @override
//   Stream<List<WorkspaceMeetingModel>> watchMeetings(String projectId) =>
//       const Stream.empty();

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
//     if (title.trim().isEmpty) throw Exception('Meeting title is required.');
//     if (durationMinutes <= 0) throw Exception('Duration must be positive.');
//     lastCreatedTitle = title;
//     return 'm_1';
//   }

//   @override
//   Future<void> updateMeetingStatus({
//     required String projectId,
//     required String meetingId,
//     required String actorId,
//     required MeetingStatus nextStatus,
//   }) async {
//     lastStatus = nextStatus;
//   }

//   @override
//   Future<void> updateMeetingParticipants({
//     required String projectId,
//     required String meetingId,
//     required String actorId,
//     required List<String> participantIds,
//   }) async {}
// }

// void main() {
//   test('WorkspaceMeetingModel serialization & lifecycle transitions', () {
//     final now = DateTime.utc(2026, 8, 1, 10, 0);
//     final m = WorkspaceMeetingModel.fromMap('m1', {
//       'projectId': 'p1',
//       'title': 'Sprint Planning',
//       'agenda': 'Backlog grooming',
//       'scheduledAt': Timestamp.fromDate(now),
//       'durationMinutes': 45,
//       'organizerId': 'u1',
//       'meetingUrl': 'https://meet.google.com/abc-defg-hij',
//       'participantIds': ['u1', 'u2'],
//       'status': 'scheduled',
//     });
//     expect(m.isJoinable, isTrue);
//     expect(m.endsAt, now.add(const Duration(minutes: 45)));
//     expect(
//       WorkspaceMeetingModel.isValidTransition(
//         MeetingStatus.completed,
//         MeetingStatus.scheduled,
//       ),
//       isFalse,
//     );
//     expect(
//       WorkspaceMeetingModel.isValidTransition(
//         MeetingStatus.scheduled,
//         MeetingStatus.cancelled,
//       ),
//       isTrue,
//     );
//   });

//   test('meeting model reads legacy event ID and writes canonical field', () {
//     final meeting = WorkspaceMeetingModel.fromMap('m1', {
//       'projectId': 'p1',
//       'title': 'Planning',
//       'scheduledAt': Timestamp.fromDate(DateTime.utc(2030, 1, 1, 12)),
//       'durationMinutes': 30,
//       'organizerId': 'u1',
//       'googleCalendarEventId': 'legacy-event',
//     });

//     expect(meeting.calendarEventId, 'legacy-event');
//     final serialized = meeting.toMap();
//     expect(serialized['calendarEventId'], 'legacy-event');
//     expect(serialized.containsKey('googleCalendarEventId'), isFalse);
//   });

//   test(
//     'WorkspaceMeetingModel rejects malformed scheduled date and duration',
//     () {
//       final malformed = <String, dynamic>{
//         'projectId': 'p1',
//         'title': 'Planning',
//         'scheduledAt': 'not-a-date',
//         'durationMinutes': 30,
//         'organizerId': 'u1',
//       };
//       expect(
//         () => WorkspaceMeetingModel.fromMap('m1', malformed),
//         throwsFormatException,
//       );
//       malformed['scheduledAt'] = Timestamp.fromDate(DateTime.utc(2026, 8, 1));
//       malformed['durationMinutes'] = 0;
//       expect(
//         () => WorkspaceMeetingModel.fromMap('m1', malformed),
//         throwsFormatException,
//       );
//     },
//   );

//   test(
//     'MeetingRoomCubit schedules meeting & handles validation errors',
//     () async {
//       final ds = _FakeMeetingDataSource();
//       final cubit = MeetingRoomCubit(ds);

//       await cubit.createMeeting(
//         projectId: 'p1',
//         actorId: 'u1',
//         title: 'Weekly Sync',
//         scheduledAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
//         durationMinutes: 30,
//       );
//       expect(ds.lastCreatedTitle, 'Weekly Sync');
//       expect(cubit.state.successMessage, 'Meeting scheduled.');

//       await cubit.createMeeting(
//         projectId: 'p1',
//         actorId: 'u1',
//         title: '',
//         scheduledAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
//         durationMinutes: 30,
//       );
//       expect(cubit.state.error, contains('Meeting title is required.'));
//       await cubit.close();
//     },
//   );

//   testWidgets('MeetingRoomScreen renders empty state cleanly', (tester) async {
//     final ds = _FakeMeetingDataSource();
//     final cubit = MeetingRoomCubit(ds);

//     await tester.pumpWidget(
//       ScreenUtilInit(
//         designSize: const Size(390, 844),
//         builder: (_, _) => MaterialApp(
//           theme: AppTheme.light,
//           home: BlocProvider.value(
//             value: cubit,
//             child: const MeetingRoomScreen(projectId: 'p1', actorId: 'u1'),
//           ),
//         ),
//       ),
//     );
//     await tester.pump();
//     expect(find.text('No Meetings Scheduled'), findsOneWidget);
//     expect(find.text('Schedule Meeting'), findsOneWidget);
//     await cubit.close();
//   });
// }
