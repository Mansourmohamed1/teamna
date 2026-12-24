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
    test(
      'primary leader has every workspace permission and admin privilege',
      () {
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
      },
    );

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
        WorkspacePermissionPolicy.canCreateTasks(project, member, 'co-leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canEditProject(project, member, 'co-leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canAssignTasks(project, member, 'co-leader'),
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
        WorkspacePermissionPolicy.canCompleteLeaveHandoff(project, 'co-leader'),
        isFalse,
      );
    });

    test('manageMembers permits removal of regular members only', () {
      final manager = coLeader({'manageMembers': true});
      final regularMember = developer();
      final otherCoLeader = coLeader({'manageMembers': false});
      final owner = ProjectMemberProfile(
        userId: 'leader',
        membership: const ProjectMemberModel(
          userId: 'leader',
          role: 'Leader',
          leadershipRole: 'leader',
        ),
        leadershipRole: WorkspaceLeadershipRole.leader,
      );

      expect(
        WorkspacePermissionPolicy.canRemoveMember(
          project: project,
          actorMember: manager,
          targetMember: regularMember,
          userId: 'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canRemoveMember(
          project: project,
          actorMember: manager,
          targetMember: otherCoLeader,
          userId: 'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canRemoveMember(
          project: project,
          actorMember: manager,
          targetMember: owner,
          userId: 'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canRemoveMember(
          project: project,
          actorMember: manager,
          targetMember: regularMember,
          userId: 'dev',
        ),
        isFalse,
      );
    });

    test('developer has no administrative permissions even if permissions map has flags', () {
      final dev = developer();

      expect(
        WorkspacePermissionPolicy.canEditProject(project, dev, 'dev'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageApplications(project, dev, 'dev'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageTasks(project, dev, 'dev'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canCreateTasks(project, dev, 'dev'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canRemoveMembers(project, 'dev'),
        isFalse,
      );
    });

    test('stale leader membership does not grant primary-owner authority', () {
      final staleLeader = ProjectMemberProfile(
        userId: 'former-leader',
        membership: const ProjectMemberModel(
          userId: 'former-leader',
          role: 'Leader',
          leadershipRole: 'leader',
        ),
        leadershipRole: WorkspaceLeadershipRole.leader,
      );

      expect(
        WorkspacePermissionPolicy.can(
          project,
          staleLeader,
          'former-leader',
          WorkspacePermission.manageTasks,
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageRoles(
          project,
          staleLeader,
          'former-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canAccessLeadershipWorkspace(
          project,
          staleLeader,
          'former-leader',
        ),
        isFalse,
      );
    });

    test(
      'active co-leaders use the leadership workspace but inactive ones do not',
      () {
        final activeCoLeader = coLeader(const {});
        final removedCoLeader = ProjectMemberProfile(
          userId: 'co-leader',
          membership: const ProjectMemberModel(
            userId: 'co-leader',
            role: 'developer',
            leadershipRole: 'coLeader',
            status: 'removed',
          ),
          leadershipRole: WorkspaceLeadershipRole.coLeader,
          permissions: const {'manageTasks': true},
        );

        expect(
          WorkspacePermissionPolicy.canAccessLeadershipWorkspace(
            project,
            activeCoLeader,
            'co-leader',
          ),
          isTrue,
        );
        expect(
          WorkspacePermissionPolicy.canAccessLeadershipWorkspace(
            project,
            removedCoLeader,
            'co-leader',
          ),
          isFalse,
        );
        expect(
          WorkspacePermissionPolicy.canManageTasks(
            project,
            removedCoLeader,
            'co-leader',
          ),
          isFalse,
        );
      },
    );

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

    test('meeting permissions are explicit for co-leaders and unavailable to members', () {
      final creator = coLeader({'createMeetings': true});
      final manager = coLeader({'manageMeetings': true});
      final dev = developer();

      expect(
        WorkspacePermissionPolicy.canCreateMeetings(
          project,
          creator,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canManageMeetings(
          project,
          creator,
          'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageMeetings(
          project,
          manager,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canCreateMeetings(project, dev, 'dev'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageMeetings(project, dev, 'dev'),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canCreateMeetings(project, null, 'leader'),
        isTrue,
      );
    });

    test('meeting managers can administer organizer calendar events', () {
      expect(
        WorkspacePermissionPolicy.canManageMeetingCalendar(
          actorId: 'co-leader',
          organizerId: 'leader',
          hasMeetingManagementAccess: true,
          actorCalendarConnected: false,
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canManageMeetingCalendar(
          actorId: 'member',
          organizerId: 'leader',
          hasMeetingManagementAccess: false,
          actorCalendarConnected: true,
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageMeetingCalendar(
          actorId: 'organizer',
          organizerId: 'organizer',
          hasMeetingManagementAccess: true,
          actorCalendarConnected: false,
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageMeetingCalendar(
          actorId: 'organizer',
          organizerId: 'organizer',
          hasMeetingManagementAccess: true,
          actorCalendarConnected: true,
        ),
        isTrue,
      );
    });

    test('new workspace permissions inherit legacy grants only when unset', () {
      final legacy = coLeader({
        'editProject': true,
        'manageApplications': true,
      });
      final explicitDenial = coLeader({
        'editProject': true,
        'manageApplications': true,
        'manageRoles': false,
        'manageRecruitment': false,
        'inviteMembers': false,
      });
      final inviteOnly = coLeader({'inviteMembers': true});

      expect(
        WorkspacePermissionPolicy.canManageRoles(project, legacy, 'co-leader'),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canManageRecruitment(
          project,
          legacy,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canInviteMembers(
          project,
          legacy,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canInviteMembers(
          project,
          inviteOnly,
          'co-leader',
        ),
        isTrue,
      );
      expect(
        WorkspacePermissionPolicy.canManageRoles(
          project,
          explicitDenial,
          'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canManageRecruitment(
          project,
          explicitDenial,
          'co-leader',
        ),
        isFalse,
      );
      expect(
        WorkspacePermissionPolicy.canInviteMembers(
          project,
          explicitDenial,
          'co-leader',
        ),
        isFalse,
      );
    });
  });
}
