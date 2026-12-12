import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class HomeProjectEntity {
  final String id;
  final String ownerId;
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
  final String? imageUrl;
  final String leaderName;
  final bool verified;
  final bool acceptingApplications;
  final bool hasExplicitSeatLimit;

  const HomeProjectEntity({
    required this.id,
    this.ownerId = '',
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
    this.imageUrl,
    this.leaderName = 'Team Leader',
    this.verified = false,
    this.acceptingApplications = true,
    this.hasExplicitSeatLimit = false,
  });

  bool get isEligibleForRecommendation {
    if (status.trim().toLowerCase() != 'published') return false;
    if (!acceptingApplications) return false;
    if (hasExplicitSeatLimit && totalOpenSeats <= 0) return false;
    return true;
  }

  ProjectEntity toCreateProjectEntity() {
    final safeRoles = List<TeamRoleEntity>.from(roles);
    final safeStack = List<String>.from(techStack);

    return ProjectEntity(
      id: id,
      ownerId: ownerId,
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
      coverImageUrl: imageUrl,
    );
  }

  ExploreProjectEntity toExploreProjectEntity() {
    final commitmentLabel = duration.isNotEmpty && duration != 'Not specified'
        ? '$hoursPerWeek · $duration'
        : hoursPerWeek;
    final openRoleItems = roles
        .map(
          (r) => ExploreRoleEntity(
            title: r.title,
            commitment: commitmentLabel,
            filled: r.count <= 0,
          ),
        )
        .toList();
    final totalMembersCount = (activeMembers + totalOpenSeats) > activeMembers
        ? (activeMembers + totalOpenSeats)
        : activeMembers;

    return ExploreProjectEntity(
      id: id,
      title: projectName,
      description: problemStatement,
      category: domainId.trim().isEmpty ? 'General' : domainId.trim(),
      age: 'New',
      match: 'Recommended',
      roles: roles.map((r) => r.title).toList(),
      stack: techStack,
      openRoles: openRoleItems.isNotEmpty
          ? openRoleItems
          : [
              ExploreRoleEntity(
                title: 'Contributor',
                commitment: commitmentLabel,
                filled: false,
              ),
            ],
      leader: leaderName.trim().isEmpty ? 'Team Leader' : leaderName.trim(),
      verified: verified,
      members: activeMembers,
      totalMembers: totalMembersCount,
      commitment: commitmentLabel,
      stage: 'Building',
      isRemote: true,
    );
  }
}
