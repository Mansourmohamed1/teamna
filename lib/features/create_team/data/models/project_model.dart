import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';

class ProjectModel extends ProjectEntity {
  const ProjectModel({
    super.id,
    required super.ownerId,
    required super.projectName,
    required super.problemStatement,
    required super.domain,
    super.mainTrackId,
    super.mainTrackName,
    super.selectedTrackIds = const [],
    super.selectedSpecializationIds = const [],
    super.customTracks = const [],
    super.dismissedRoleKeys = const [],
    required super.techStack,
    super.structuredTechnologies,
    required super.roles,
    required super.hoursPerWeek,
    required super.duration,
    required super.terms,
    required super.requireExitHandoff,
    required super.status,
    super.projectUrl,
    super.coverImageUrl,
    super.recruitmentOpensAt,
    super.recruitmentDeadline,
  });

  factory ProjectModel.fromEntity(ProjectEntity entity) {
    return ProjectModel(
      id: entity.id,
      ownerId: entity.ownerId,
      projectName: entity.projectName,
      problemStatement: entity.problemStatement,
      domain: entity.domain,
      mainTrackId: entity.mainTrackId,
      mainTrackName: entity.mainTrackName,
      selectedTrackIds: entity.selectedTrackIds,
      selectedSpecializationIds: entity.selectedSpecializationIds,
      customTracks: entity.customTracks,
      dismissedRoleKeys: entity.dismissedRoleKeys,
      techStack: entity.techStack,
      structuredTechnologies: entity.structuredTechnologies,
      roles: entity.roles,
      hoursPerWeek: entity.hoursPerWeek,
      duration: entity.duration,
      terms: entity.terms,
      requireExitHandoff: entity.requireExitHandoff,
      status: entity.status,
      projectUrl: entity.projectUrl,
      coverImageUrl: entity.coverImageUrl,
      recruitmentOpensAt: entity.recruitmentOpensAt,
      recruitmentDeadline: entity.recruitmentDeadline,
    );
  }

  int _parseWeeklyHours() {
    if (hoursPerWeek.contains('Under')) return 4;
    if (hoursPerWeek.contains('10h+')) return 12;
    return 8;
  }

  int _parseDurationWeeks() {
    final match = RegExp(r'\d+').firstMatch(duration);
    return match != null ? int.parse(match.group(0)!) : 8;
  }

  String _parseTermKey() {
    return terms.toLowerCase().contains('open') ? 'open_source' : 'learning';
  }

  Map<String, dynamic> toFirestore({
    required String docId,
    required String url,
    bool clearLegacyImageFields = false,
  }) {
    return {
      'id': docId,
      'activeMembers': 1,
      'createdAt': FieldValue.serverTimestamp(),
      'createdByUserId': ownerId,
      'domainId': domain.toLowerCase(),
      if (mainTrackId != null && mainTrackId!.trim().isNotEmpty)
        'mainTrackId': mainTrackId!.trim(),
      if (mainTrackName != null && mainTrackName!.trim().isNotEmpty)
        'mainTrackName': mainTrackName!.trim(),
      if (selectedTrackIds.isNotEmpty) 'selectedTrackIds': selectedTrackIds,
      if (selectedSpecializationIds.isNotEmpty)
        'selectedSpecializationIds': selectedSpecializationIds,
      if (customTracks.isNotEmpty)
        'customTracks': customTracks.map((t) => t.toMap()).toList(),
      if (dismissedRoleKeys.isNotEmpty) 'dismissedRoleKeys': dismissedRoleKeys,
      'projectName': projectName,
      'problemStatement': problemStatement,
      'techStack': techStack,
      if (structuredTechnologies.isNotEmpty)
        'technologies': structuredTechnologies.map((t) => t.toMap()).toList(),
      'totalOpenSeats': totalOpenSeats,
      'status': status,
      if (recruitmentOpensAt != null)
        'recruitmentOpensAt': Timestamp.fromDate(recruitmentOpensAt!.toUtc()),
      if (recruitmentDeadline != null)
        'recruitmentDeadline': Timestamp.fromDate(recruitmentDeadline!.toUtc()),
      'projectUrl': url,
      'coverImage': coverImageUrl,
      if (clearLegacyImageFields) ...{'imageUrl': null, 'projectImage': null},
      'commitment': {
        'durationType': 'preset',
        'durationWeeks': _parseDurationWeeks(),
        'requireExitHandoff': requireExitHandoff,
        'term': _parseTermKey(),
        'weeklyHours': _parseWeeklyHours(),
      },
    };
  }
}
