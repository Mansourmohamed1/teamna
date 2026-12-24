import 'tech_catalog_entity.dart';
import 'team_role_entity.dart';

class ProjectEntity {
  final String? id;
  final String ownerId;
  final String projectName;
  final String problemStatement;
  final String domain;
  final String? mainTrackId;
  final String? mainTrackName;
  final List<String> selectedTrackIds;
  final List<String> selectedSpecializationIds;
  final List<CustomTrackEntry> customTracks;
  final List<String> dismissedRoleKeys;
  final List<String> techStack;
  final List<ProjectTechnologyEntry> structuredTechnologies;
  final List<TeamRoleEntity> roles;
  final String hoursPerWeek;
  final String duration;
  final String terms;
  final bool requireExitHandoff;
  final String status; // 'published' or 'draft'
  final String? projectUrl;
  final String? coverImageUrl;
  final DateTime? recruitmentOpensAt;
  final DateTime? recruitmentDeadline;

  const ProjectEntity({
    this.id,
    required this.ownerId,
    required this.projectName,
    required this.problemStatement,
    required this.domain,
    this.mainTrackId,
    this.mainTrackName,
    this.selectedTrackIds = const [],
    this.selectedSpecializationIds = const [],
    this.customTracks = const [],
    this.dismissedRoleKeys = const [],
    required this.techStack,
    this.structuredTechnologies = const [],
    required this.roles,
    required this.hoursPerWeek,
    required this.duration,
    required this.terms,
    required this.requireExitHandoff,
    required this.status,
    this.projectUrl,
    this.coverImageUrl,
    this.recruitmentOpensAt,
    this.recruitmentDeadline,
  });

  int get totalOpenSeats => roles.fold(0, (sum, role) => sum + role.count);
}
