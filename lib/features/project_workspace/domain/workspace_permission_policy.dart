import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';

class WorkspacePermissionPolicy {
  const WorkspacePermissionPolicy._();

  static bool isPrimaryLeader(ProjectWorkspaceModel project, String userId) =>
      userId.trim().isNotEmpty && project.createdByUserId == userId;

  /// Determines whether the user belongs on the leadership workspace route.
  /// A legacy `role: leader` label alone is not trusted after ownership moves;
  /// delegated co-leaders still use this route, with actions gated separately.
  static bool canAccessLeadershipWorkspace(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) {
    if (isPrimaryLeader(project, userId)) return true;
    if (!_isActiveCoLeader(member)) return false;
    return true;
  }

  static bool _isActiveCoLeader(ProjectMemberProfile? member) {
    if (member?.isCoLeader != true) return false;
    final membership = member!.membership;
    final status = membership.status.trim().toLowerCase();
    return membership.isActive &&
        status != 'removed' &&
        status != 'left' &&
        status != 'inactive';
  }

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
    // The project owner field is the trusted source of leadership. A stale or
    // legacy membership label must not grant owner privileges in the UI when
    // the backend would reject the corresponding operation.
    if (isPrimaryLeader(project, userId)) {
      return true;
    }
    return _isActiveCoLeader(member) &&
        (member?.permissions[permission.name] ?? false);
  }

  /// Legacy projects used `editProject` as their only workspace delegation.
  /// Keep that behavior only when the newer permission has never been stored;
  /// an explicit false value is an intentional denial.
  static bool _canWithLegacyFallback(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
    WorkspacePermission permission,
    WorkspacePermission legacyPermission,
  ) {
    if (isPrimaryLeader(project, userId)) {
      return true;
    }
    if (!_isActiveCoLeader(member)) return false;
    final settings = member!.permissions;
    return settings.containsKey(permission.name)
        ? settings[permission.name] == true
        : settings[legacyPermission.name] == true;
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

  static bool canManageRoles(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => _canWithLegacyFallback(
    project,
    member,
    userId,
    WorkspacePermission.manageRoles,
    WorkspacePermission.editProject,
  );

  static bool canManageRecruitment(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => _canWithLegacyFallback(
    project,
    member,
    userId,
    WorkspacePermission.manageRecruitment,
    WorkspacePermission.editProject,
  );

  static bool canInviteMembers(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => _canWithLegacyFallback(
    project,
    member,
    userId,
    WorkspacePermission.inviteMembers,
    WorkspacePermission.manageApplications,
  );

  static bool canManageMembers(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => can(project, member, userId, WorkspacePermission.manageMembers);

  static bool canCreateMeetings(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => can(project, member, userId, WorkspacePermission.createMeetings);

  static bool canManageMeetings(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
  ) => can(project, member, userId, WorkspacePermission.manageMeetings);

  /// The Google Calendar service acts with the meeting organizer's stored
  /// refresh token for an authorized leader/meeting manager. An organizer
  /// still needs their own connected account to manage their Calendar event.
  static bool canManageMeetingCalendar({
    required String actorId,
    required String organizerId,
    required bool hasMeetingManagementAccess,
    required bool actorCalendarConnected,
  }) =>
      hasMeetingManagementAccess &&
      (actorId != organizerId || actorCalendarConnected);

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

  static bool canRemoveMembers(ProjectWorkspaceModel project, String userId) =>
      isPrimaryLeader(project, userId);

  static bool canRemoveMember({
    required ProjectWorkspaceModel project,
    required ProjectMemberProfile? actorMember,
    required ProjectMemberProfile targetMember,
    required String userId,
  }) {
    if (targetMember.userId == userId ||
        targetMember.userId == project.createdByUserId ||
        targetMember.isLeader ||
        targetMember.isCoLeader) {
      return false;
    }
    return canManageMembers(project, actorMember, userId);
  }

  /// Completing a leave handoff deletes membership and requires primary leader authority.
  static bool canCompleteLeaveHandoff(
    ProjectWorkspaceModel project,
    String userId,
  ) => isPrimaryLeader(project, userId);
}
