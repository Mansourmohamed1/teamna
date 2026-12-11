import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';

class WorkspacePermissionPolicy {
  const WorkspacePermissionPolicy._();

  static bool isPrimaryLeader(ProjectWorkspaceModel project, String userId) =>
      userId.trim().isNotEmpty && project.createdByUserId == userId;

  static ProjectMemberProfile? resolveMember(
    ProjectWorkspaceModel project,
    List<ProjectMemberProfile> liveMembers,
    String userId,
  ) {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return null;

    for (final member in liveMembers) {
      if (member.userId == cleanId) return member;
    }

    final snapshotMember = project.members[cleanId];
    if (snapshotMember == null) return null;

    final rawLeadership = snapshotMember.leadershipRole.trim();
    final isLegacyLeader = snapshotMember.role.trim().toLowerCase() == 'leader';
    final leadershipRole = WorkspaceLeadershipRole.values.firstWhere(
      (role) => role.name == rawLeadership,
      orElse: () => isLegacyLeader || isPrimaryLeader(project, cleanId)
          ? WorkspaceLeadershipRole.leader
          : WorkspaceLeadershipRole.member,
    );

    return ProjectMemberProfile(
      membership: snapshotMember,
      userId: cleanId,
      leadershipRole: leadershipRole,
      permissions: snapshotMember.permissions,
    );
  }

  static bool can(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
    WorkspacePermission permission,
  ) {
    if (isPrimaryLeader(project, userId) || member?.isLeader == true) {
      return true;
    }
    return member?.isCoLeader == true &&
        (member?.permissions[permission.name] ?? false);
  }

  static bool canEditProject(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => can(project, member, userId, WorkspacePermission.editProject);

  static bool canManageApplications(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => can(project, member, userId, WorkspacePermission.manageApplications);

  static bool canManageTasks(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => can(project, member, userId, WorkspacePermission.manageTasks);

  static bool canCreateTasks(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) =>
      canManageTasks(project, member, userId) ||
      can(project, member, userId, WorkspacePermission.createTasks);

  static bool canAssignTasks(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) =>
      canManageTasks(project, member, userId) ||
      can(project, member, userId, WorkspacePermission.assignTasks);

  /// Only the project's primary creator can change co-leader roles or remove members.
  static bool canManageLeadership(
    ProjectWorkspaceModel project,
    String userId,
  ) => isPrimaryLeader(project, userId);

  static bool canRemoveMembers(
    ProjectWorkspaceModel project,
    String userId,
  ) => isPrimaryLeader(project, userId);

  /// Completing a leave handoff deletes membership and requires primary leader authority.
  static bool canCompleteLeaveHandoff(
    ProjectWorkspaceModel project,
    String userId,
  ) => isPrimaryLeader(project, userId);
}
