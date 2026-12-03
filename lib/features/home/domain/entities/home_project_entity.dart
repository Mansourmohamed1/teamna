import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class HomeProjectEntity {
  final String id;
  final String projectName;
  final String problemStatement;
  final String domainId;
  final List<String> techStack;
  final List<TeamRoleEntity> roles;
  final int totalOpenSeats;
  final int activeMembers;
  final String hoursPerWeek;
  final String duration;
  final String terms;
  final bool requireExitHandoff;
  final String status;

  const HomeProjectEntity({
    required this.id,
    required this.projectName,
    required this.problemStatement,
    required this.domainId,
    required this.techStack,
    this.roles = const <TeamRoleEntity>[],
    required this.totalOpenSeats,
    required this.activeMembers,
    required this.hoursPerWeek,
    required this.duration,
    this.terms = 'Learning project',
    this.requireExitHandoff = true,
    required this.status,
  });

  ProjectEntity toCreateProjectEntity() {
    final safeRoles = List<TeamRoleEntity>.from(roles);
    final safeStack = List<String>.from(techStack);

    return ProjectEntity(
      id: id,
      ownerId: '',
      projectName: projectName,
      problemStatement: problemStatement,
      domain: domainId,
      techStack: safeStack,
      roles: safeRoles,
      hoursPerWeek: hoursPerWeek,
      duration: duration,
      terms: terms,
      requireExitHandoff: requireExitHandoff,
      status: status,
    );
  }
}
