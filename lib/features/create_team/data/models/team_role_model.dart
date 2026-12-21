import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class TeamRoleModel extends TeamRoleEntity {
  const TeamRoleModel({
    super.templateId,
    required super.title,
    required super.subtitle,
    required super.category,
    super.count = 0,
    super.sourceSpecializationIds = const [],
    super.isManuallyModified = false,
    super.skills = const [],
  });

  factory TeamRoleModel.fromMap(Map<String, dynamic> map) {
    final rawSkills = map['skills'];
    final parsedSkills = rawSkills is List
        ? rawSkills
              .map(ProjectSkillRequirement.fromDynamic)
              .where((s) => s.name.isNotEmpty)
              .toList()
        : const <ProjectSkillRequirement>[];
    return TeamRoleModel(
      templateId: map['templateId']?.toString(),
      title: map['title'] ?? '',
      subtitle: map['subtitle'] ?? '',
      category: map['category'] ?? 'mobile',
      count: map['totalSeats'] ?? map['count'] ?? 0,
      sourceSpecializationIds:
          (map['sourceSpecializationIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isManuallyModified: map['isManuallyModified'] == true,
      skills: parsedSkills,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (templateId != null && templateId!.trim().isNotEmpty)
        'templateId': templateId!.trim(),
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'totalSeats': count,
      'filledSeats': 0,
      if (sourceSpecializationIds.isNotEmpty)
        'sourceSpecializationIds': sourceSpecializationIds,
      if (isManuallyModified) 'isManuallyModified': true,
      if (skills.isNotEmpty) 'skills': skills.map((s) => s.toMap()).toList(),
    };
  }

  factory TeamRoleModel.fromEntity(TeamRoleEntity entity) {
    return TeamRoleModel(
      templateId: entity.templateId,
      title: entity.title,
      subtitle: entity.subtitle,
      category: entity.category,
      count: entity.count,
      sourceSpecializationIds: entity.sourceSpecializationIds,
      isManuallyModified: entity.isManuallyModified,
      skills: entity.skills,
    );
  }
}
