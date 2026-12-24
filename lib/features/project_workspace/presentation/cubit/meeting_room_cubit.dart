import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/notifications/data/services/meeting_push_sender.dart';
import 'package:t2mna/features/project_workspace/data/datasources/google_calendar_data_source.dart';
import 'package:t2mna/features/project_workspace/data/datasources/meeting_room_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_meeting_model.dart';

class MeetingRoomState {
  const MeetingRoomState({
    this.loading = false,
    this.submitting = false,
    this.meetings = const [],
    this.googleConnected = false,
    this.googleAccountSignedIn = false,
    this.googleCalendarPermissionGranted = false,
    this.googleEmail = '',
    this.googleRequiresReconnect = false,
    this.googleStatusUnavailable = false,
    this.googleConnectionError,
    this.error,
    this.watchError,
    this.successMessage,
  });

  final bool loading;
  final bool submitting;
  final List<WorkspaceMeetingModel> meetings;
  final bool googleConnected;
  final bool googleAccountSignedIn;
  final bool googleCalendarPermissionGranted;
  final String googleEmail;
  final bool googleRequiresReconnect;
  final bool googleStatusUnavailable;
  final String? googleConnectionError;
  final String? error;
  final String? watchError;
  final String? successMessage;

  MeetingRoomState copyWith({
    bool? loading,
    bool? submitting,
    List<WorkspaceMeetingModel>? meetings,
    bool? googleConnected,
    bool? googleAccountSignedIn,
    bool? googleCalendarPermissionGranted,
    String? googleEmail,
    bool? googleRequiresReconnect,
    bool? googleStatusUnavailable,
    String? googleConnectionError,
    String? error,
    String? watchError,
    bool clearWatchError = false,
    String? successMessage,
    bool clearFeedback = false,
  }) {
    return MeetingRoomState(
      loading: loading ?? this.loading,
      submitting: submitting ?? this.submitting,
      meetings: meetings ?? this.meetings,
      googleConnected: googleConnected ?? this.googleConnected,
      googleAccountSignedIn:
          googleAccountSignedIn ?? this.googleAccountSignedIn,
      googleCalendarPermissionGranted:
          googleCalendarPermissionGranted ??
          this.googleCalendarPermissionGranted,
      googleEmail: googleEmail ?? this.googleEmail,
      googleRequiresReconnect:
          googleRequiresReconnect ?? this.googleRequiresReconnect,
      googleStatusUnavailable:
          googleStatusUnavailable ?? this.googleStatusUnavailable,
      googleConnectionError: clearFeedback
          ? null
          : (googleConnectionError ?? this.googleConnectionError),
      error: clearFeedback ? null : (error ?? this.error),
      watchError: clearWatchError ? null : (watchError ?? this.watchError),
      successMessage: clearFeedback
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

class MeetingRoomCubit extends Cubit<MeetingRoomState> {
  MeetingRoomCubit(this._dataSource, {GoogleCalendarDataSource? googleCalendar})
    : _googleCalendar = googleCalendar,
      super(const MeetingRoomState());

  final MeetingRoomRemoteDataSource _dataSource;
  final GoogleCalendarDataSource? _googleCalendar;
  StreamSubscription<List<WorkspaceMeetingModel>>? _sub;
  int _watchGeneration = 0;

  void _emitSafely(MeetingRoomState next) {
    if (!isClosed) emit(next);
  }

  Future<void> loadGoogleConnectionStatus() async {
    final client = _googleCalendar;
    if (client == null) return;
    try {
      final accountEmail = await client.accountEmail;
      final connectedEmail = await client.connectedEmail;
      _emitSafely(
        state.copyWith(
          googleConnected: connectedEmail != null,
          googleAccountSignedIn: accountEmail != null,
          googleCalendarPermissionGranted: connectedEmail != null,
          googleEmail: connectedEmail ?? accountEmail ?? '',
          googleRequiresReconnect: false,
          googleStatusUnavailable: false,
          googleConnectionError: null,
        ),
      );
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      _emitSafely(
        state.copyWith(
          googleStatusUnavailable: true,
          googleConnectionError: message,
        ),
      );
    }
  }

  Future<bool> connectGoogleCalendar() async {
    final client = _googleCalendar;
    if (client == null) return false;
    try {
      final email = await client.connect();
      _emitSafely(
        state.copyWith(
          googleConnected: true,
          googleAccountSignedIn: true,
          googleCalendarPermissionGranted: true,
          googleEmail: email ?? '',
          googleStatusUnavailable: false,
          googleConnectionError: null,
        ),
      );
      return true;
    } catch (e) {
      _emitSafely(
        state.copyWith(
          googleConnectionError: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
      return false;
    }
  }

  Future<void> disconnectGoogle() async {
    final client = _googleCalendar;
    if (client == null) return;
    try {
      await client.disconnect();
      _emitSafely(
        state.copyWith(
          googleConnected: false,
          googleAccountSignedIn: false,
          googleCalendarPermissionGranted: false,
          googleEmail: '',
          googleRequiresReconnect: false,
          successMessage: 'Google Calendar disconnected.',
        ),
      );
    } catch (e) {
      _emitSafely(
        state.copyWith(error: e.toString().replaceFirst('Exception: ', '')),
      );
    }
  }

  void watchMeetings(String projectId) {
    final previous = _sub;
    _sub = null;
    if (previous != null) unawaited(previous.cancel());
    final generation = ++_watchGeneration;
    // Clear the prior project's snapshot immediately so a slow or failed new
    // subscription can never leave another project's meetings on screen.
    _emitSafely(
      state.copyWith(loading: true, meetings: const [], clearFeedback: true),
    );
    _sub = _dataSource
        .watchMeetings(projectId)
        .listen(
          (meetings) {
            if (generation == _watchGeneration)
              _emitSafely(
                state.copyWith(
                  loading: false,
                  meetings: meetings,
                  clearWatchError: true,
                ),
              );
          },
          onError: (e) {
            if (generation == _watchGeneration)
              _emitSafely(
                state.copyWith(
                  loading: false,
                  watchError: e.toString().replaceFirst('Exception: ', ''),
                  error: e.toString().replaceFirst('Exception: ', ''),
                ),
              );
          },
        );
  }

  Future<void> refreshMeetings(String projectId) async {
    watchMeetings(projectId);
    await loadGoogleConnectionStatus();
  }

  @override
  Future<void> close() async {
    ++_watchGeneration;
    await _sub?.cancel();
    _sub = null;
    await super.close();
  }

  void clearFeedback() => _emitSafely(state.copyWith(clearFeedback: true));

  Future<List<MeetingParticipantOption>> loadProjectParticipants({
    required String projectId,
    required String actorId,
  }) async {
    try {
      return await _dataSource.getProjectParticipants(
        projectId: projectId,
        actorId: actorId,
      );
    } catch (error) {
      _emitSafely(
        state.copyWith(
          error: 'Could not load project members: ${error.toString()}',
        ),
      );
      return const [];
    }
  }

  Future<bool> createMeetingWithGoogleMeet({
    required String projectId,
    required String meetingId,
    required String actorId,
    required String title,
    String agenda = '',
    required DateTime scheduledAtUtc,
    required int durationMinutes,
    List<String> participantIds = const [],
  }) async {
    if (state.submitting) return false;
    _emitSafely(state.copyWith(submitting: true, clearFeedback: true));
    try {
      final client = _googleCalendar;
      if (client == null) {
        _emitSafely(
          state.copyWith(
            submitting: false,
            error: 'Google Calendar service is unavailable.',
          ),
        );
        return false;
      }
      final result = await client.createMeeting(
        projectId: projectId,
        meetingId: meetingId,
        actorId: actorId,
        title: title,
        agenda: agenda,
        scheduledAtUtc: scheduledAtUtc,
        durationMinutes: durationMinutes,
        participantIds: participantIds,
      );
      try {
        await MeetingPushSender.instance.notifyTeam(
          projectId: projectId,
          meetingId: meetingId,
          eventType: 'meeting_created',
        );
      } catch (pushError) {
        debugPrint('Meeting created but push notification failed: $pushError');
      }
      _emitSafely(
        state.copyWith(
          submitting: false,
          successMessage: (result['uninvitedParticipantCount'] as int? ?? 0) > 0
              ? 'Meeting scheduled. Some members had no valid email and were not invited.'
              : 'Meeting scheduled with Google Meet.',
        ),
      );
      return true;
    } catch (e) {
      _emitSafely(
        state.copyWith(
          submitting: false,
          error: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
      return false;
    }
  }

  Future<bool> updateMeetingWithGoogleCalendar({
    required String projectId,
    required String meetingId,
    required String actorId,
    String? title,
    String? agenda,
    DateTime? scheduledAtUtc,
    int? durationMinutes,
  }) async {
    if (state.submitting) return false;
    final client = _googleCalendar;
    if (client == null) {
      _emitSafely(
        state.copyWith(
          submitting: false,
          error: 'Google Calendar client is not configured.',
        ),
      );
      return false;
    }
    _emitSafely(state.copyWith(submitting: true, clearFeedback: true));
    try {
      final operationId = await client.updateMeeting(
        projectId: projectId,
        meetingId: meetingId,
        actorId: actorId,
        title: title,
        agenda: agenda,
        scheduledAtUtc: scheduledAtUtc,
        durationMinutes: durationMinutes,
      );
      try {
        await MeetingPushSender.instance.notifyTeam(
          projectId: projectId,
          meetingId: meetingId,
          eventType: 'meeting_rescheduled',
          operationId: operationId,
        );
      } catch (pushError) {
        debugPrint('Meeting updated but push notification failed: $pushError');
      }
      _emitSafely(
        state.copyWith(
          submitting: false,
          successMessage: 'Meeting updated and synced.',
        ),
      );
      return true;
    } catch (e) {
      _emitSafely(
        state.copyWith(
          submitting: false,
          error: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
      return false;
    }
  }

  Future<void> updateStatus({
    required String projectId,
    required String meetingId,
    required String actorId,
    required MeetingStatus nextStatus,
  }) async {
    if (state.submitting) return;
    _emitSafely(state.copyWith(submitting: true, clearFeedback: true));
    try {
      final client = _googleCalendar;
      if (nextStatus == MeetingStatus.cancelled) {
        if (client == null) {
          _emitSafely(
            state.copyWith(
              submitting: false,
              error: 'Google Calendar service is unavailable.',
            ),
          );
          return;
        }
        await client.cancelMeeting(
          projectId: projectId,
          meetingId: meetingId,
          actorId: actorId,
        );
        try {
          await MeetingPushSender.instance.notifyTeam(
            projectId: projectId,
            meetingId: meetingId,
            eventType: 'meeting_cancelled',
          );
        } catch (pushError) {
          debugPrint(
            'Meeting cancelled but push notification failed: $pushError',
          );
        }
      } else {
        await _dataSource.updateMeetingStatus(
          projectId: projectId,
          meetingId: meetingId,
          actorId: actorId,
          nextStatus: nextStatus,
        );
      }
      _emitSafely(
        state.copyWith(submitting: false, successMessage: 'Meeting updated.'),
      );
    } catch (e) {
      _emitSafely(
        state.copyWith(
          submitting: false,
          error: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
