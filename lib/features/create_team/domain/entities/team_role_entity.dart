import 'tech_catalog_entity.dart';

class TeamRoleEntity {
  final String? templateId;
  final String title;
  final String subtitle;
  final String
  category; // 'mobile', 'backend', 'design', 'qa' لتحديد الأيقونة في الـ UI
  final int count;
  final List<String> sourceSpecializationIds;
  final bool isManuallyModified;
  final List<ProjectSkillRequirement> skills;

  const TeamRoleEntity({
    this.templateId,
    required this.title,
    required this.subtitle,
    required this.category,
    this.count = 0,
    this.sourceSpecializationIds = const [],
    this.isManuallyModified = false,
    this.skills = const [],
  });

  String get identityKey =>
      (templateId != null && templateId!.trim().isNotEmpty)
      ? templateId!.trim()
      : title.trim().toLowerCase();

  bool get isGenerated => sourceSpecializationIds.isNotEmpty;

  String get sourceLabel {
    if (category == 'custom' && !isGenerated) return 'Custom';
    if (isManuallyModified) return 'Customized';
    if (isGenerated) return 'Suggested';
    return 'Custom';
  }

  int get mustHaveCount =>
      skills.where((s) => s.priority == SkillPriority.mustHave).length;

  int get niceToHaveCount =>
      skills.where((s) => s.priority == SkillPriority.niceToHave).length;

  TeamRoleEntity copyWith({
    String? templateId,
    String? title,
    String? subtitle,
    String? category,
    int? count,
    List<String>? sourceSpecializationIds,
    bool? isManuallyModified,
    List<ProjectSkillRequirement>? skills,
  }) {
    return TeamRoleEntity(
      templateId: templateId ?? this.templateId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      count: count ?? this.count,
      sourceSpecializationIds:
          sourceSpecializationIds ?? this.sourceSpecializationIds,
      isManuallyModified: isManuallyModified ?? this.isManuallyModified,
      skills: skills ?? this.skills,
    );
  }
}
