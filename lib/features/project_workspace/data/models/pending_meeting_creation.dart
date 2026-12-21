import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists an in-flight create operation so an uncertain Calendar API result
/// can be explicitly recovered with the same Firestore and event identity.
class PendingMeetingCreation {
  const PendingMeetingCreation({
    required this.meetingId,
    required this.title,
    required this.agenda,
    required this.scheduledAtUtc,
    required this.durationMinutes,
    this.participantIds = const [],
  });

  final String meetingId;
  final String title;
  final String agenda;
  final DateTime scheduledAtUtc;
  final int durationMinutes;
  final List<String> participantIds;

  Map<String, Object> toJson() => {
    'meetingId': meetingId,
    'title': title,
    'agenda': agenda,
    'scheduledAtUtc': scheduledAtUtc.toUtc().toIso8601String(),
    'durationMinutes': durationMinutes,
    'participantIds': participantIds,
  };

  factory PendingMeetingCreation.fromJson(Map<String, dynamic> json) {
    final id = json['meetingId'];
    final title = json['title'];
    final agenda = json['agenda'];
    final scheduled = DateTime.tryParse('${json['scheduledAtUtc'] ?? ''}');
    final duration = json['durationMinutes'];
    final rawParticipants = json['participantIds'] ?? const <String>[];
    if (id is! String ||
        id.isEmpty ||
        title is! String ||
        agenda is! String ||
        scheduled == null ||
        duration is! int ||
        duration < 1 ||
        duration > 480 ||
        rawParticipants is! List ||
        rawParticipants.any(
          (id) => id is! String || id.trim().isEmpty,
        )) {
      throw const FormatException('Invalid pending meeting creation.');
    }
    return PendingMeetingCreation(
      meetingId: id,
      title: title,
      agenda: agenda,
      scheduledAtUtc: scheduled.toUtc(),
      durationMinutes: duration,
      participantIds: List<String>.unmodifiable(
        rawParticipants.cast<String>(),
      ),
    );
  }

  bool hasSamePayload({
    required String title,
    required String agenda,
    required DateTime scheduledAtUtc,
    required int durationMinutes,
    List<String> participantIds = const [],
  }) =>
      this.title == title &&
      this.agenda == agenda &&
      this.scheduledAtUtc.isAtSameMomentAs(scheduledAtUtc.toUtc()) &&
      this.durationMinutes == durationMinutes &&
      this.participantIds.toSet().containsAll(participantIds) &&
      participantIds.toSet().containsAll(this.participantIds);
}

class PendingMeetingCreationStore {
  const PendingMeetingCreationStore(this._preferences);
  final SharedPreferences _preferences;

  String _prefix(String projectId, String actorId) =>
      'pending_meeting_creation_${projectId}_$actorId';

  String _key(String projectId, String actorId, String meetingId) =>
      '${_prefix(projectId, actorId)}_$meetingId';

  List<PendingMeetingCreation> readAll(String projectId, String actorId) {
    final prefix = _prefix(projectId, actorId);
    final byId = <String, PendingMeetingCreation>{};
    final legacy = _decode(_preferences.getString(prefix));
    if (legacy != null) byId[legacy.meetingId] = legacy;

    final operationPrefix = '${prefix}_';
    for (final key in _preferences.getKeys()) {
      if (!key.startsWith(operationPrefix)) continue;
      final pending = _decode(_preferences.getString(key));
      if (pending != null) byId[pending.meetingId] = pending;
    }
    return List.unmodifiable(byId.values);
  }

  PendingMeetingCreation? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return PendingMeetingCreation.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> write(
    String projectId,
    String actorId,
    PendingMeetingCreation pending,
  ) => _preferences.setString(
    _key(projectId, actorId, pending.meetingId),
    jsonEncode(pending.toJson()),
  );

  Future<void> clear(String projectId, String actorId, String meetingId) async {
    await _preferences.remove(_key(projectId, actorId, meetingId));
    // Clear the legacy singleton only when it describes the same operation.
    if (_decode(_preferences.getString(_prefix(projectId, actorId)))
            ?.meetingId ==
        meetingId) {
      await _preferences.remove(_prefix(projectId, actorId));
    }
  }
}
