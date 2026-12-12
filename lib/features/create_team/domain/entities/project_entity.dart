import 'team_role_entity.dart';

class ProjectEntity {
  final String? id;
  final String ownerId;
  final String projectName;
  final String problemStatement;
  final String domain;
  final List<String> techStack;
  final List<TeamRoleEntity> roles;
  final String hoursPerWeek;
  final String duration;
  final String terms;
  final bool requireExitHandoff;
  final String status; // 'published' or 'draft'
  final String? projectUrl;
  final String? coverImageUrl;

  const ProjectEntity({
    this.id,
    required this.ownerId,
    required this.projectName,
    required this.problemStatement,
    required this.domain,
    required this.techStack,
    required this.roles,
    required this.hoursPerWeek,
    required this.duration,
    required this.terms,
    required this.requireExitHandoff,
    required this.status,
    this.projectUrl,
    this.coverImageUrl,
  });

  int get totalOpenSeats => roles.fold(0, (sum, role) => sum + role.count);
}
