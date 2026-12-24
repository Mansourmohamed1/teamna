import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as calendar;

const calendarEventScope = 'https://www.googleapis.com/auth/calendar.events';

/// Owns the Google authorization and Calendar API boundary for Meeting Room.
/// Google credentials stay inside the Google Sign-In plugin and are never
/// written to Firestore or local preferences.
class GoogleCalendarDataSource {
  GoogleCalendarDataSource({
    required GoogleSignIn googleSignIn,
    required FirebaseFirestore firestore,
  }) : _googleSignIn = googleSignIn,
       _firestore = firestore;

  final GoogleSignIn _googleSignIn;
  final FirebaseFirestore _firestore;
  Future<void>? _initialization;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authSubscription;
  GoogleSignInAccount? _user;

  Future<void> _initialize() => _initialization ??= _restoreUser();

  Future<void> _restoreUser() async {
    _authSubscription ??= _googleSignIn.authenticationEvents.listen((event) {
      if (event is GoogleSignInAuthenticationEventSignIn) {
        _user = event.user;
      } else if (event is GoogleSignInAuthenticationEventSignOut) {
        _user = null;
      }
    });
    try {
      final attempt = _googleSignIn.attemptLightweightAuthentication();
      if (attempt != null) _user = await attempt;
    } catch (_) {
      _user = null;
    }
  }

  Future<bool> get isConnected async {
    await _initialize();
    final user = _user;
    if (user == null) return false;
    try {
      return await user.authorizationClient.authorizationForScopes(const [
            calendarEventScope,
          ]) !=
          null;
    } catch (_) {
      return false;
    }
  }

  /// True when Google account authentication exists, independently of whether
  /// Calendar scope was granted. Call [isConnected] to check Calendar access.
  Future<bool> get hasGoogleAccount async {
    await _initialize();
    return _user != null;
  }

  Future<bool> get hasCalendarPermission => isConnected;

  Future<String?> get connectedEmail async {
    await _initialize();
    return await isConnected ? _user?.email : null;
  }

  Future<String?> get accountEmail async {
    await _initialize();
    return _user?.email;
  }

  Future<String?> connect() async {
    await _initialize();
    final user = await _googleSignIn.authenticate();
    _user = user;
    final authorization = await user.authorizationClient.authorizeScopes(const [
      calendarEventScope,
    ]);
    // Access token is deliberately not exposed or persisted by this class.
    authorization.accessToken;
    return user.email;
  }

  Future<void> disconnect() async {
    await _initialize();
    final user = _user;
    if (user != null) await _googleSignIn.disconnect();
    await _googleSignIn.signOut();
    _user = null;
  }

  Future<calendar.CalendarApi> _api() async {
    await _initialize();
    final user = _user;
    if (user == null) throw StateError('Connect a Google account first.');
    final authorization = await user.authorizationClient.authorizationForScopes(
      const [calendarEventScope],
    );
    if (authorization == null) {
      throw StateError(
        'Google Calendar permission is missing. Reconnect and approve Calendar access.',
      );
    }
    final client = authorization.authClient(scopes: const [calendarEventScope]);
    return calendar.CalendarApi(client);
  }

  static String eventIdFor(String projectId, String meetingId) {
    final digest = sha256.convert(utf8.encode('$projectId:$meetingId'));
    return 't2mna${digest.toString().substring(0, 40)}';
  }

  DocumentReference<Map<String, dynamic>> _meeting(
    String projectId,
    String id,
  ) => _firestore
      .collection('projects')
      .doc(projectId)
      .collection('meetings')
      .doc(id);

  Future<Map<String, dynamic>> createMeeting({
    required String projectId,
    required String meetingId,
    required String actorId,
    required String title,
    required String agenda,
    required DateTime scheduledAtUtc,
    required int durationMinutes,
    required List<String> participantIds,
    String organizerName = '',
    String organizerEmail = '',
    Map<String, String> participantEmails = const {},
  }) async {
    await _initialize();
    final cleanTitle = title.trim();
    final cleanOrganizerEmail = organizerEmail.trim().isNotEmpty
        ? organizerEmail.trim().toLowerCase()
        : (_user?.email ?? '').trim().toLowerCase();
    if (meetingId.trim().isEmpty || meetingId.contains('/')) {
      throw ArgumentError('Meeting identifier is invalid.');
    }
    if (cleanTitle.isEmpty) throw ArgumentError('Meeting title is required.');
    if (durationMinutes < 1 || durationMinutes > 480) {
      throw ArgumentError(
        'Meeting duration must be between 1 and 480 minutes.',
      );
    }
    if (participantIds.toSet().length > 49) {
      throw ArgumentError('A meeting can include at most 50 people.');
    }
    if (!scheduledAtUtc.toUtc().isAfter(DateTime.now().toUtc())) {
      throw ArgumentError('Meeting must be scheduled in the future.');
    }
    if (_user == null) {
      throw StateError('Connect a Google account before scheduling a meeting.');
    }
    // Validate Google Calendar authorization before reserving a Firestore
    // meeting document. Otherwise a missing scope leaves a stuck `creating`
    // record and blocks retries until its lease expires.
    final api = await _api();
    final activeGoogleEmail = (_user?.email ?? '').trim().toLowerCase();
    final ref = _meeting(projectId, meetingId);
    final projectRef = _firestore.collection('projects').doc(projectId);
    final eventId = eventIdFor(projectId, meetingId);
    final members = <String>{actorId, ...participantIds}.toList();
    final lease = '${actorId}_${DateTime.now().microsecondsSinceEpoch}';
    final now = DateTime.now().toUtc();

    await _firestore.runTransaction((tx) async {
      final projectSnap = await tx.get(projectRef);
      final meetingSnap = await tx.get(ref);
      if (!projectSnap.exists) throw StateError('Project not found.');
      final project = projectSnap.data() ?? const <String, dynamic>{};
      final ownerId = (project['createdByUserId'] ?? '').toString();
      if (ownerId != actorId) {
        final actorMemberSnap = await tx.get(
          projectRef.collection('members').doc(actorId),
        );
        final actorMember = actorMemberSnap.data();
        final actorPermissions = Map<String, dynamic>.from(
          actorMember?['permissions'] as Map? ?? const <String, dynamic>{},
        );
        if (actorMember?['leadershipRole'] != 'coLeader' ||
            actorPermissions['createMeetings'] != true) {
          throw StateError(
            'Only the project leader or an authorized co-leader can schedule a Google Meet.',
          );
        }
      }
      for (final uid in members.where(
        (uid) => uid != actorId && uid != ownerId,
      )) {
        if (!(await tx.get(projectRef.collection('members').doc(uid))).exists) {
          throw StateError('Every participant must be a project member.');
        }
      }
      if (meetingSnap.exists) {
        final old = meetingSnap.data()!;
        final previousGoogleEmail = (old['organizerGoogleEmail'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        if (previousGoogleEmail.isNotEmpty &&
            activeGoogleEmail.isNotEmpty &&
            previousGoogleEmail != activeGoogleEmail) {
          throw StateError(
            'Reconnect the Google account that originally created this meeting to recover it.',
          );
        }
        final oldStart = (old['scheduledAt'] as Timestamp?)?.toDate();
        final oldParticipants = List<String>.from(
          old['participantIds'] as List? ?? const <String>[],
        );
        final samePayload =
            old['title'] == cleanTitle &&
            (old['agenda'] ?? '') == agenda.trim() &&
            oldStart?.toUtc().isAtSameMomentAs(scheduledAtUtc.toUtc()) ==
                true &&
            old['durationMinutes'] == durationMinutes &&
            oldParticipants.toSet().containsAll(members) &&
            members.toSet().containsAll(oldParticipants);
        if (old['organizerId'] != actorId ||
            old['calendarEventId'] != eventId ||
            !samePayload) {
          throw StateError(
            'Meeting ID is already used by a different operation.',
          );
        }
        if (old['calendarSyncStatus'] == 'created' &&
            (old['meetingUrl'] as String? ?? '').isNotEmpty)
          return;
        final leaseUntil = old['operationLeaseUntil'] as Timestamp?;
        if (leaseUntil != null && leaseUntil.toDate().isAfter(now)) {
          throw StateError(
            'Meeting creation is already being recovered. Retry shortly.',
          );
        }
        tx.update(ref, {
          'calendarSyncStatus': 'creating',
          'operationLeaseOwner': lease,
          'operationLeaseUntil': Timestamp.fromDate(
            now.add(const Duration(minutes: 2)),
          ),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        tx.set(ref, {
          'id': meetingId,
          'projectId': projectId,
          'title': cleanTitle,
          'agenda': agenda.trim(),
          'scheduledAt': Timestamp.fromDate(scheduledAtUtc.toUtc()),
          'durationMinutes': durationMinutes,
          'organizerId': actorId,
          'organizerName': organizerName,
          'meetingType': 'general',
          'meetingUrl': '',
          'participantIds': members,
          'status': 'scheduled',
          'calendarEventId': eventId,
          'googleCalendarId': 'primary',
          'organizerGoogleEmail': cleanOrganizerEmail,
          'conferenceStatus': 'pending',
          'calendarSyncStatus': 'creating',
          'operationLeaseOwner': lease,
          'operationLeaseUntil': Timestamp.fromDate(
            now.add(const Duration(minutes: 2)),
          ),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    try {
      final resolvedEmails = <String>{};
      for (final participantId in participantIds) {
        if (participantId == actorId) continue;
        final supplied = participantEmails[participantId];
        String? email = supplied;
        if (email == null || !_isValidEmail(email)) {
          try {
            final profile = await _firestore
                .collection('users')
                .doc(participantId)
                .get();
            email = profile.data()?['email'] as String?;
          } catch (_) {
            // A profile that cannot be read is omitted; no guessed address
            // is ever sent to Google.
          }
        }
        if (email != null && _isValidEmail(email)) {
          resolvedEmails.add(email.trim().toLowerCase());
        }
      }

      calendar.Event event;
      // Recovery path: a lost response must never issue a second event insert.
      try {
        event = await api.events.get('primary', eventId);
      } on calendar.DetailedApiRequestError catch (e) {
        if (e.status != 404) rethrow;
        final attendees = resolvedEmails
            .map((email) => calendar.EventAttendee(email: email))
            .toList();
        final start = scheduledAtUtc.toUtc();
        event = await api.events.insert(
          calendar.Event(
            id: eventId,
            summary: cleanTitle,
            description: agenda.trim(),
            start: calendar.EventDateTime(dateTime: start),
            end: calendar.EventDateTime(
              dateTime: start.add(Duration(minutes: durationMinutes)),
            ),
            attendees: attendees,
            conferenceData: calendar.ConferenceData(
              createRequest: calendar.CreateConferenceRequest(
                requestId: eventId,
                conferenceSolutionKey: calendar.ConferenceSolutionKey(
                  type: 'hangoutsMeet',
                ),
              ),
            ),
          ),
          'primary',
          conferenceDataVersion: 1,
          sendUpdates: attendees.isEmpty ? 'none' : 'all',
        );
      }

      final deadline = DateTime.now().add(const Duration(seconds: 30));
      while (_meetUrl(event) == null && DateTime.now().isBefore(deadline)) {
        final status = event.conferenceData?.createRequest?.status?.statusCode;
        if (status == 'failure') {
          throw StateError('Google Meet conference generation failed.');
        }
        await Future<void>.delayed(const Duration(seconds: 2));
        event = await api.events.get('primary', eventId);
      }
      final meetUrl = _meetUrl(event);
      if (meetUrl == null) {
        await ref.update({
          'conferenceStatus': 'pending',
          'calendarSyncStatus': 'pending_conference',
          'operationLeaseUntil': Timestamp.fromDate(DateTime.now()),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        throw StateError(
          'Calendar event exists; Meet link is still pending. Retry to recover it.',
        );
      }
      await ref.update({
        'meetingUrl': meetUrl,
        'conferenceStatus':
            event.conferenceData?.createRequest?.status?.statusCode ??
            'success',
        'calendarSyncStatus': 'created',
        'operationLeaseOwner': FieldValue.delete(),
        'operationLeaseUntil': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final invitedEmails =
          (event.attendees ?? const <calendar.EventAttendee>[])
              .map((attendee) => (attendee.email ?? '').toLowerCase())
              .where((email) => email.isNotEmpty)
              .toSet();
      final actuallyInvited = invitedEmails.intersection(resolvedEmails);
      final requestedParticipantCount = participantIds
          .where((id) => id != actorId)
          .toSet()
          .length;
      return {
        'eventId': eventId,
        'meetUrl': meetUrl,
        'uninvitedParticipantCount':
            (requestedParticipantCount - actuallyInvited.length)
                .clamp(0, 50)
                .toInt(),
        'invitedCount': actuallyInvited.length,
        'resolvedValidCount': resolvedEmails.length,
      };
    } catch (_) {
      await _releaseLeaseIfOwned(ref, lease);
      rethrow;
    }
  }

  Future<void> _releaseLeaseIfOwned(
    DocumentReference<Map<String, dynamic>> ref,
    String lease,
  ) async {
    try {
      await _firestore.runTransaction((tx) async {
        final snapshot = await tx.get(ref);
        if (!snapshot.exists ||
            snapshot.data()?['operationLeaseOwner'] != lease) {
          return;
        }
        tx.update(ref, {
          'calendarSyncStatus': 'recovery_required',
          'operationLeaseOwner': FieldValue.delete(),
          'operationLeaseUntil': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (_) {
      // Preserve the original Calendar/Firestore error. A still-held lease
      // expires on its own if Firestore is unavailable during cleanup.
    }
  }

  Future<void> _ensureOrganizerGoogleAccount(
    Map<String, dynamic> meetingData,
  ) async {
    final expected = (meetingData['organizerGoogleEmail'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (expected.isEmpty) return;
    final current = (await accountEmail ?? '').trim().toLowerCase();
    if (current != expected) {
      throw StateError(
        'Connect $expected to manage this meeting in Google Calendar.',
      );
    }
  }

  Future<String> updateMeeting({
    required String projectId,
    required String meetingId,
    required String actorId,
    String? title,
    String? agenda,
    DateTime? scheduledAtUtc,
    int? durationMinutes,
  }) async {
    final ref = _meeting(projectId, meetingId);
    final operationId = ref.collection('updates').doc().id;
    final snap = await ref.get();
    if (!snap.exists) throw StateError('Meeting not found.');
    final data = snap.data()!;
    if (data['organizerId'] != actorId) {
      throw StateError(
        'Only the organizer can update its Google Calendar event.',
      );
    }
    await _ensureOrganizerGoogleAccount(data);
    final calendarId = (data['googleCalendarId'] ?? 'primary').toString();
    final eventId = (data['calendarEventId'] ?? '').toString();
    if (eventId.isEmpty)
      throw StateError('This meeting has no linked Calendar event.');
    if (scheduledAtUtc != null &&
        !scheduledAtUtc.toUtc().isAfter(DateTime.now().toUtc())) {
      throw ArgumentError('Meeting must be rescheduled to a future time.');
    }
    final duration =
        durationMinutes ?? (data['durationMinutes'] as num).toInt();
    if (duration < 1 || duration > 480)
      throw ArgumentError('Invalid meeting duration.');
    final oldStart = (data['scheduledAt'] as Timestamp).toDate().toUtc();
    final start = scheduledAtUtc?.toUtc() ?? oldStart;
    await (await _api()).events.patch(
      calendar.Event(
        summary: title?.trim(),
        description: agenda?.trim(),
        start: scheduledAtUtc == null
            ? null
            : calendar.EventDateTime(dateTime: start),
        end: scheduledAtUtc == null && durationMinutes == null
            ? null
            : calendar.EventDateTime(
                dateTime: start.add(Duration(minutes: duration)),
              ),
      ),
      calendarId,
      eventId,
      sendUpdates: 'all',
    );
    await ref.update({
      if (title != null) 'title': title.trim(),
      if (agenda != null) 'agenda': agenda.trim(),
      if (scheduledAtUtc != null) 'scheduledAt': Timestamp.fromDate(start),
      'durationMinutes': duration,
      'calendarSyncStatus': 'created',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return operationId;
  }

  Future<void> cancelMeeting({
    required String projectId,
    required String meetingId,
    required String actorId,
  }) async {
    final ref = _meeting(projectId, meetingId);
    final snap = await ref.get();
    if (!snap.exists) throw StateError('Meeting not found.');
    final data = snap.data()!;
    if (data['organizerId'] != actorId) {
      throw StateError(
        'Only the meeting organizer can cancel this Calendar event.',
      );
    }
    if (data['status'] == 'cancelled') return;
    await _ensureOrganizerGoogleAccount(data);
    final calendarId = (data['googleCalendarId'] ?? 'primary').toString();
    final eventId = (data['calendarEventId'] ?? '').toString();
    if (eventId.isNotEmpty) {
      try {
        await (await _api()).events.delete(
          calendarId,
          eventId,
          sendUpdates: 'all',
        );
      } on calendar.DetailedApiRequestError catch (error) {
        if (error.status != 404 && error.status != 410) rethrow;
      }
    }
    await ref.update({
      'status': 'cancelled',
      'calendarSyncStatus': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static String? _meetUrl(calendar.Event event) {
    final uri = event.conferenceData?.entryPoints
        ?.where((entry) => entry.entryPointType == 'video')
        .map((entry) => entry.uri ?? '')
        .firstWhere(
          (value) => value.startsWith('https://meet.google.com/'),
          orElse: () => '',
        );
    final link = uri?.isNotEmpty == true ? uri : event.hangoutLink;
    final parsed = Uri.tryParse(link ?? '');
    return parsed != null &&
            parsed.scheme == 'https' &&
            parsed.host == 'meet.google.com'
        ? parsed.toString()
        : null;
  }

  static bool _isValidEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());
}
