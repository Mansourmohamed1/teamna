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

  group('WorkspacePermissionPolicy', () {
    test('primary leader has every workspace permission', () {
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

    test('co-leader has only permissions explicitly granted', () {
      final member = coLeader({'createTasks': true});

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
        WorkspacePermissionPolicy.can(
          project,
          member,
          'co-leader',
          WorkspacePermission.manageMembers,
        ),
        isFalse,
      );
    });
  });
}
