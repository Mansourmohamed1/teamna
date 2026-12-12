import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';

void main() {
  const project = ProjectWorkspaceModel(
    id: 'project-1',
    projectName: 'Workspace',
    projectUrl: '',
    problemStatement: '',
    domainId: '',
    status: 'published',
    createdByUserId: 'leader',
    techStack: [],
    totalOpenSeats: 0,
    commitment: ProjectCommitmentModel(
      durationType: '',
      durationWeeks: 0,
      requireExitHandoff: false,
      term: '',
      weeklyHours: 0,
    ),
    members: {},
    requiredRoles: {},
  );

  ProjectMemberProfile coLeader(Map<String, bool> permissions) =>
      ProjectMemberProfile(
        userId: 'co-leader',
        membership: const ProjectMemberModel(
          userId: 'co-leader',
          role: 'developer',
          leadershipRole: 'coLeader',
        ),
        leadershipRole: WorkspaceLeadershipRole.coLeader,
        permissions: permissions,
      );

  ProjectMemberProfile developer() => ProjectMemberProfile(
    userId: 'dev',
    membership: const ProjectMemberModel(
      userId: 'dev',
      role: 'Flutter Developer',
      leadershipRole: 'member',
    ),
    leadershipRole: WorkspaceLeadershipRole.member,
    permissions: const {'editProject': true},
  );

  group('WorkspacePermissionPolicy', () {
    test('primary leader has every workspace permission and admin privilege', () {
      expect(
        WorkspacePermissionPolicy.isPrimaryLeader(project, 'leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canManageLeadership(project, 'leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canRemoveMembers(project, 'leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canCompleteLeaveHandoff(project, 'leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.can(
          project,
          null,
          'leader',
          WorkspacePermission.manageMembers,
        ),
        isTrue,
      );
    });

    test('co-leader has only permissions explicitly granted and never leadership/remove', () {
      final member = coLeader({'createTasks': true, 'editProject': true});

      expect(
        WorkspacePermissionPolicy.can(
          project,
          member,
          'co-leader',
          WorkspacePermission.createTasks,
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canCreateTasks(
          project,
          member,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canEditProject(
          project,
          member,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canAssignTasks(
          project,
          member,
          'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageApplications(
          project,
          member,
          'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageLeadership(project, 'co-leader'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canRemoveMembers(project, 'co-leader'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canCompleteLeaveHandoff(
          project,
          'co-leader',
        ),
        isFalse,
      );
    });

    test('developer has no administrative permissions even if permissions map has flags', () {
      final dev = developer();

      expect(WorkspacePermissionPolicy.canEditProject(project, dev, 'dev'), isFalse);
      expect(WorkspacePermissionPolicy.canManageApplications(project, dev, 'dev'), isFalse);
      expect(WorkspacePermissionPolicy.canManageTasks(project, dev, 'dev'), isFalse);
      expect(WorkspacePermissionPolicy.canCreateTasks(project, dev, 'dev'), isFalse);
      expect(WorkspacePermissionPolicy.canRemoveMembers(project, 'dev'), isFalse);
    });

    test('manageTasks implies createTasks and assignTasks', () {
      final taskLead = coLeader({'manageTasks': true});

      expect(
        WorkspacePermissionPolicy.canCreateTasks(
          project,
          taskLead,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canAssignTasks(
          project,
          taskLead,
          'co-leader',
        ),
        isTrue,
      );
    });
  });
}
