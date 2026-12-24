import 'package:cloud_firestore/cloud_firestore.dart';

enum MeetingStatus { scheduled, ongoing, completed, cancelled }

/// Time-derived presentation state. Persisted status remains unchanged.
enum MeetingPhase { upcoming, live, ended, cancelled }

enum MeetingType { standup, planning, review, general }

class MeetingParticipantOption {
  const MeetingParticipantOption({
    required this.userId,
    required this.displayName,
    this.email = '',
  });

  final String userId;
  final String displayName;
  final String email;
}

class WorkspaceMeetingModel {
  const WorkspaceMeetingModel({
    required this.id,
    required this.projectId,
    required this.title,
    this.agenda = '',
    required this.scheduledAt,
    required this.durationMinutes,
    required this.organizerId,
    this.organizerName = '',
    this.meetingType = MeetingType.general,
    this.meetingUrl = '',
    this.participantIds = const [],
    this.status = MeetingStatus.scheduled,
    this.createdAt,
    this.updatedAt,
    this.calendarEventId,
    this.googleCalendarId,
    this.organizerGoogleEmail,
    this.conferenceStatus,
    this.calendarSyncStatus,
    this.lastSyncErrorCode,
  });

  final String id;
  final String projectId;
  final String title;
  final String agenda;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String organizerId;
  final String organizerName;
  final MeetingType meetingType;
  final String meetingUrl;
  final List<String> participantIds;
  final MeetingStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? calendarEventId;
  final String? googleCalendarId;
  final String? organizerGoogleEmail;
  final String? conferenceStatus;
  final String? calendarSyncStatus;
  final String? lastSyncErrorCode;

  DateTime get endsAt => scheduledAt.add(Duration(minutes: durationMinutes));

  MeetingPhase phaseAt(DateTime now) {
    if (status == MeetingStatus.cancelled) return MeetingPhase.cancelled;
    if (status == MeetingStatus.completed) return MeetingPhase.ended;
    if (!now.isBefore(endsAt)) return MeetingPhase.ended;
    if (now.isBefore(scheduledAt)) return MeetingPhase.upcoming;
    return MeetingPhase.live;
  }

  bool canJoinAt(DateTime now) =>
      phaseAt(now) == MeetingPhase.live && _isGoogleMeetUrl(meetingUrl);

  bool get isJoinable => canJoinAt(DateTime.now());

  static bool _isGoogleMeetUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.toLowerCase() == 'meet.google.com' &&
        uri.userInfo.isEmpty;
  }

  static bool isValidTransition(MeetingStatus from, MeetingStatus to) {
    if (from == to) return true;
    switch (from) {
      case MeetingStatus.scheduled:
        return to == MeetingStatus.ongoing ||
            to == MeetingStatus.completed ||
            to == MeetingStatus.cancelled;
      case MeetingStatus.ongoing:
        return to == MeetingStatus.completed || to == MeetingStatus.cancelled;
      case MeetingStatus.completed:
      case MeetingStatus.cancelled:
        return false;
    }
  }

  factory WorkspaceMeetingModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic v, String field) {
      if (v is Timestamp) return v.toDate().toUtc();
      if (v is DateTime) return v.toUtc();
      if (v is String) {
        final parsed = DateTime.tryParse(v);
        if (parsed != null) return parsed.toUtc();
      }
      throw FormatException('Meeting $field is missing or invalid.');
    }

    DateTime? parseNullableDate(dynamic v) {
      if (v is Timestamp) return v.toDate().toUtc();
      if (v is DateTime) return v.toUtc();
      if (v is String) return DateTime.tryParse(v)?.toUtc();
      return null;
    }

    final rawStatus = (map['status'] ?? 'scheduled').toString().trim();
    final status = MeetingStatus.values.firstWhere(
      (s) => s.name == rawStatus,
      orElse: () => throw FormatException('Invalid meeting status: $rawStatus'),
    );

    final rawType = (map['meetingType'] ?? 'general').toString().trim();
    final type = MeetingType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => MeetingType.general,
    );

    return WorkspaceMeetingModel(
      id: id,
      projectId: _requiredString(map, 'projectId'),
      title: _requiredString(map, 'title'),
      agenda: (map['agenda'] ?? '').toString(),
      scheduledAt: parseDate(map['scheduledAt'], 'scheduledAt'),
      durationMinutes: _duration(map['durationMinutes']),
      organizerId: _requiredString(map, 'organizerId'),
      organizerName: (map['organizerName'] ?? '').toString(),
      meetingType: type,
      meetingUrl: (map['meetingUrl'] ?? '').toString(),
      participantIds: _participantIds(map['participantIds']),
      status: status,
      createdAt: parseNullableDate(map['createdAt']),
      updatedAt: parseNullableDate(map['updatedAt']),
      calendarEventId: (map['calendarEventId'] ?? map['googleCalendarEventId'])
          ?.toString(),
      googleCalendarId: map['googleCalendarId']?.toString(),
      organizerGoogleEmail: map['organizerGoogleEmail']?.toString(),
      conferenceStatus: map['conferenceStatus']?.toString(),
      calendarSyncStatus: map['calendarSyncStatus']?.toString(),
      lastSyncErrorCode: map['lastSyncErrorCode']?.toString(),
    );
  }

  static String _requiredString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Meeting $key is missing or invalid.');
    }
    return value;
  }

  static int _duration(dynamic value) {
    if (value is! num || value != value.round() || value < 1 || value > 480) {
      throw const FormatException('Meeting duration is invalid.');
    }
    return value.toInt();
  }

  static List<String> _participantIds(dynamic value) {
    if (value == null) return const [];
    if (value is! List ||
        value.any((id) => id is! String || id.trim().isEmpty)) {
      throw const FormatException('Meeting participants are invalid.');
    }
    return List<String>.unmodifiable(value.cast<String>());
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'projectId': projectId,
    'title': title,
    'agenda': agenda,
    'scheduledAt': Timestamp.fromDate(scheduledAt.toUtc()),
    'durationMinutes': durationMinutes,
    'organizerId': organizerId,
    'organizerName': organizerName,
    'meetingType': meetingType.name,
    'meetingUrl': meetingUrl,
    'participantIds': participantIds,
    'status': status.name,
    if (calendarEventId != null) 'calendarEventId': calendarEventId,
    if (googleCalendarId != null) 'googleCalendarId': googleCalendarId,
    if (organizerGoogleEmail != null)
      'organizerGoogleEmail': organizerGoogleEmail,
    if (conferenceStatus != null) 'conferenceStatus': conferenceStatus,
    if (calendarSyncStatus != null) 'calendarSyncStatus': calendarSyncStatus,
    if (lastSyncErrorCode != null) 'lastSyncErrorCode': lastSyncErrorCode,
  };
}
