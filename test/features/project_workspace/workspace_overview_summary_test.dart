import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member_profile.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_overview_summary.dart';

ProjectWorkspaceModel _buildProject({
  int durationWeeks = 8,
  int weeklyHours = 10,
  Map<String, ProjectMemberModel>? members,
}) {
  return ProjectWorkspaceModel(
    id: 'proj_1',
    projectName: 'Campus Carpool',
    projectUrl: 't2mna.app/p/carpool',
    problemStatement: 'Connect campus commuters safely and reliably.',
    domainId: 'transport',
    status: 'published',
    createdByUserId: 'leader_1',
    createdAt: DateTime(2026, 12, 1),
    techStack: const ['Flutter', 'Firebase', 'BLoC', 'Dart'],
    totalOpenSeats: 4,
    commitment: ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: durationWeeks,
      requireExitHandoff: true,
      term: 'learning',
      weeklyHours: weeklyHours,
    ),
    members:
        members ??
        {
          'leader_1': ProjectMemberModel(
            userId: 'leader_1',
            role: 'leader',
            joinedAt: DateTime(2026, 12, 1, 10),
          ),
          'dev_1': ProjectMemberModel(
            userId: 'dev_1',
            role: 'Flutter Developer',
            joinedAt: DateTime(2026, 12, 2, 11),
          ),
          'dev_2': ProjectMemberModel(
            userId: 'dev_2',
            role: 'Back-End Engineer',
            joinedAt: DateTime(2026, 12, 3, 12),
          ),
        },
    requiredRoles: const {
      'flutter_dev': ProjectRequiredRoleModel(
        category: 'mobile',
        filledSeats: 1,
        subtitle: 'Flutter · Dart',
        title: 'Flutter Developer',
        totalSeats: 2,
      ),
      'backend': ProjectRequiredRoleModel(
        category: 'backend',
        filledSeats: 1,
        subtitle: 'Firebase',
        title: 'Back-End Engineer',
        totalSeats: 2,
      ),
    },
  );
}

void main() {
  group('WorkspaceTaskModel', () {
    test('parses statuses, timestamps, assignees, and archived flag', () {
      final createdAt = Timestamp.fromDate(DateTime(2026, 12, 1, 9));
      final dueAt = Timestamp.fromDate(DateTime(2026, 12, 8, 17));

      final task = WorkspaceTaskModel.fromFirestore('t1', {
        'projectId': 'proj_1',
        'title': 'Implement Auth Flow',
        'status': 'in_review',
        'assignedTo': 'dev_1',
        'assigneeIds': ['dev_2'],
        'createdAt': createdAt,
        'dueDate': dueAt,
        'isArchived': false,
      });

      expect(task.id, 't1');
      expect(task.status, WorkspaceTaskStatus.inReview);
      expect(task.status.boardFilterIndex, 1);
      expect(task.isAssignedTo('dev_1'), isTrue);
      expect(task.isAssignedTo('dev_2'), isTrue);
      expect(task.isAssignedTo('other'), isFalse);
      expect(task.isOverdue(DateTime(2026, 12, 9, 10)), isTrue);
      expect(task.isOverdue(DateTime(2026, 12, 8, 10)), isFalse);
      expect(task.isDueSoon(DateTime(2026, 12, 6, 10)), isTrue);
      expect(task.isDueSoon(DateTime(2026, 12, 1, 10)), isFalse);

      final archived = WorkspaceTaskModel.fromFirestore('t2', {
        'projectId': 'proj_1',
        'title': 'Old Task',
        'status': 'archived',
        'dueDate': '2026-12-01T00:00:00.000',
      });
      expect(archived.isArchived, isTrue);
      expect(archived.isOverdue(DateTime(2026, 12, 10)), isFalse);

      final archivedByTimestamp = WorkspaceTaskModel.fromFirestore('t3', {
        'projectId': 'proj_1',
        'title': 'Archived via TaskManagement',
        'status': 'done',
        'archivedAt': Timestamp.fromDate(DateTime(2026, 12, 9)),
      });
      expect(archivedByTimestamp.isArchived, isTrue);
    });
  });

  group('WorkspaceOverviewSummary.compute', () {
    final now = DateTime(2026, 12, 10, 12);
    final project = _buildProject();
    final members = [
      WorkspaceMemberProfile(
        userId: 'leader_1',
        projectRole: 'leader',
        joinedAt: DateTime(2026, 12, 1, 10),
        fullName: 'Sara Mostafa',
        initials: 'SM',
      ),
      WorkspaceMemberProfile(
        userId: 'dev_1',
        projectRole: 'Flutter Developer',
        joinedAt: DateTime(2026, 12, 2, 11),
        fullName: 'Nour Adel',
        initials: 'NA',
      ),
      WorkspaceMemberProfile(
        userId: 'dev_2',
        projectRole: 'Back-End Engineer',
        joinedAt: DateTime(2026, 12, 3, 12),
        fullName: 'Omar Samir',
        initials: 'OS',
      ),
    ];

    test('handles zero tasks safely without division by zero', () {
      final summary = WorkspaceOverviewSummary.compute(
        project: project,
        tasks: const [],
        members: members,
        currentUserId: 'leader_1',
        isLeader: true,
        pendingApplicationsCount: 2,
        now: now,
      );

      expect(summary.totalActiveTasks, 0);
      expect(summary.completedActiveTasks, 0);
      expect(summary.remainingActiveTasks, 0);
      expect(summary.completionPercentage, 0.0);
      expect(summary.pendingApplicationsCount, 2);
      expect(summary.developerContributionPercentage, isNull);
    });

    test(
      'excludes archived tasks and computes leader project-wide metrics',
      () {
        final tasks = [
          WorkspaceTaskModel(
            id: '1',
            projectId: 'proj_1',
            title: 'Setup CI',
            status: WorkspaceTaskStatus.done,
            assigneeId: 'dev_1',
            completedAt: DateTime(2026, 12, 9, 14),
          ),
          WorkspaceTaskModel(
            id: '2',
            projectId: 'proj_1',
            title: 'Auth Rules',
            status: WorkspaceTaskStatus.blocked,
            assigneeId: 'dev_2',
            blockerReason: 'Needs Firebase index',
            updatedAt: DateTime(2026, 12, 10, 9),
            dueDate: DateTime(2026, 12, 8),
          ),
          WorkspaceTaskModel(
            id: '3',
            projectId: 'proj_1',
            title: 'Review Rider Map',
            status: WorkspaceTaskStatus.inReview,
            assigneeId: 'dev_1',
            updatedAt: DateTime(2026, 12, 10, 11),
            dueDate: DateTime(2026, 12, 12),
          ),
          WorkspaceTaskModel(
            id: '4',
            projectId: 'proj_1',
            title: 'Build Profile Card',
            status: WorkspaceTaskStatus.inProgress,
            assigneeId: 'dev_1',
            updatedAt: DateTime(2026, 12, 10, 8),
          ),
          WorkspaceTaskModel(
            id: '5',
            projectId: 'proj_1',
            title: 'Write Docs',
            status: WorkspaceTaskStatus.todo,
            assigneeId: 'dev_2',
            createdAt: DateTime(2026, 12, 7, 10),
          ),
          // Archived task must NOT affect completion or active counts.
          WorkspaceTaskModel(
            id: '6',
            projectId: 'proj_1',
            title: 'Archived Done Task',
            status: WorkspaceTaskStatus.done,
            isArchived: true,
            assigneeId: 'dev_1',
            updatedAt: DateTime(2026, 12, 6, 10),
          ),
        ];

        final summary = WorkspaceOverviewSummary.compute(
          project: project,
          tasks: tasks,
          members: members,
          currentUserId: 'leader_1',
          isLeader: true,
          pendingApplicationsCount: 3,
          now: now,
        );

        expect(summary.totalActiveTasks, 5);
        expect(summary.completedActiveTasks, 1);
        expect(summary.remainingActiveTasks, 4);
        expect(summary.completionPercentage, 20.0);
        expect(summary.todoCount, 1);
        expect(summary.inProgressCount, 1);
        expect(summary.inReviewCount, 1);
        expect(summary.blockedCount, 1);
        expect(summary.doneCount, 1);
        expect(summary.overdueTasks.map((t) => t.id), ['2']);
        expect(summary.blockedTasks.map((t) => t.id), ['2']);
        expect(summary.dueSoonTasks.map((t) => t.id), ['3']);
        expect(summary.pendingApplicationsCount, 3);
        expect(summary.recentActivities.first.subjectTitle, 'Review Rider Map');
      },
    );

    test('scopes developer metrics, suppresses applications, and calculates contribution', () {
      final tasks = [
        WorkspaceTaskModel(
          id: '1',
          projectId: 'proj_1',
          title: 'Dev1 Done',
          status: WorkspaceTaskStatus.done,
          assigneeId: 'dev_1',
          completedAt: DateTime(2026, 12, 9, 14),
        ),
        WorkspaceTaskModel(
          id: '2',
          projectId: 'proj_1',
          title: 'Dev1 Due Soon',
          status: WorkspaceTaskStatus.inProgress,
          assigneeId: 'dev_1',
          updatedAt: DateTime(2026, 12, 10, 11),
          dueDate: DateTime(2026, 12, 11),
        ),
        WorkspaceTaskModel(
          id: '3',
          projectId: 'proj_1',
          title: 'Dev2 Blocked Task',
          status: WorkspaceTaskStatus.blocked,
          assigneeId: 'dev_2',
          updatedAt: DateTime(2026, 12, 10, 10),
          dueDate: DateTime(2026, 12, 7),
        ),
        WorkspaceTaskModel(
          id: '4',
          projectId: 'proj_1',
          title: 'Dev2 Todo Task',
          status: WorkspaceTaskStatus.todo,
          assigneeId: 'dev_2',
          createdAt: DateTime(2026, 12, 8, 10),
        ),
      ];

      final summary = WorkspaceOverviewSummary.compute(
        project: project,
        tasks: tasks,
        members: members,
        currentUserId: 'dev_1',
        isLeader: false,
        // Even if passed non-zero, developer summary must zero out pendingApplicationsCount.
        pendingApplicationsCount: 5,
        now: now,
      );

      expect(summary.currentUserRoleLabel, 'Flutter Developer');
      expect(summary.pendingApplicationsCount, 0);
      expect(summary.totalActiveTasks, 2);
      expect(summary.completedActiveTasks, 1);
      expect(summary.completionPercentage, 50.0);
      expect(summary.inProgressCount, 1);
      expect(summary.blockedCount, 0);
      expect(summary.overdueTasks, isEmpty);
      expect(summary.dueSoonTasks.map((t) => t.id), ['2']);
      expect(summary.nextDueTask?.id, '2');
      // 1 completed by dev_1 out of 4 active project tasks = 25%.
      expect(summary.developerContributionPercentage, 25.0);
      expect(summary.projectTotalActiveTasksForContribution, 4);
      // Developer recent activities only show tasks assigned to dev_1.
      expect(summary.recentActivities.length, 2);
      expect(
        summary.recentActivities.every(
          (item) => item.task?.isAssignedTo('dev_1') ?? false,
        ),
        isTrue,
      );
    });
  });
}
