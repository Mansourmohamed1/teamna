import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/home/data/models/home_application_model.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

ProjectWorkspaceModel _project({
  required String id,
  required String name,
  String status = 'published',
  String ownerId = 'leader_1',
  Map<String, ProjectMemberModel>? members,
}) {
  return ProjectWorkspaceModel(
    id: id,
    projectName: name,
    projectUrl: 't2mna.app/p/$id',
    problemStatement: 'Problem for $name',
    domainId: 'edtech',
    status: status,
    createdByUserId: ownerId,
    createdAt: DateTime(2026, 12, 1),
    techStack: const ['Flutter', 'Firebase'],
    totalOpenSeats: 2,
    commitment: const ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: 6,
      requireExitHandoff: true,
      term: 'learning',
      weeklyHours: 8,
    ),
    members:
        members ??
        {
          ownerId: ProjectMemberModel(
            userId: ownerId,
            role: 'leader',
            leadershipRole: 'leader',
            joinedAt: DateTime(2026, 12, 1),
          ),
          'user_1': ProjectMemberModel(
            userId: 'user_1',
            role: 'Flutter Developer',
            leadershipRole: 'member',
            joinedAt: DateTime(2026, 12, 2),
          ),
        },
    requiredRoles: const {},
  );
}

HomeApplicationItem _app({
  required String id,
  required String applicantId,
  required String projectId,
  required String projectName,
  String roleTitle = 'Flutter Developer',
  String rawStatus = 'pending',
  DateTime? createdAt,
  DateTime? reviewedAt,
}) {
  return HomeApplicationItem(
    id: id,
    projectId: projectId,
    projectName: projectName,
    roleTitle: roleTitle,
    applicantId: applicantId,
    pitch: 'Excited to build this.',
    portfolioLinks: const ['https://github.com/dev'],
    weeklyHours: '10h',
    availableDays: const ['Sat', 'Mon'],
    rawStatus: rawStatus,
    status: HomeApplicationItem.parseStatus(rawStatus),
    createdAt: createdAt ?? DateTime(2026, 12, 5),
    reviewedAt: reviewedAt,
  );
}

ProjectTaskModel _task({
  required String id,
  required String projectId,
  required String title,
  String? assigneeId = 'user_1',
  ProjectTaskStatus status = ProjectTaskStatus.todo,
  DateTime? dueDate,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? archivedAt,
}) {
  return ProjectTaskModel(
    id: id,
    projectId: projectId,
    title: title,
    description: 'Description',
    type: ProjectTaskType.task,
    priority: ProjectTaskPriority.medium,
    status: status,
    reporterId: 'leader_1',
    assigneeId: assigneeId,
    dueDate: dueDate,
    createdAt: createdAt ?? DateTime(2026, 12, 3),
    updatedAt: updatedAt ?? DateTime(2026, 12, 4),
    archivedAt: archivedAt,
  );
}

void main() {
  final now = DateTime(2026, 12, 10, 14, 0);

  group('HomeApplicationModel & project mapping', () {
    test('maps Firestore application fields and project preview cleanly', () {
      final createdTs = Timestamp.fromDate(DateTime(2026, 12, 5, 9, 30));
      final reviewedTs = Timestamp.fromDate(DateTime(2026, 12, 8, 16, 0));

      final preview = HomeApplicationModel.projectPreviewFromFirestore('p1', {
        'projectName': 'StudyBuddy AI',
        'problemStatement': 'Collaborative learning platform',
        'domainId': 'edtech',
        'status': 'published',
        'techStack': ['Flutter', 'Dart'],
        'imageUrl': 'https://example.com/logo.png',
      });

      final item = HomeApplicationModel.fromFirestore('app_1', {
        'projectId': 'p1',
        'projectName': 'Old Name',
        'roleTitle': 'Mobile Engineer',
        'applicantId': 'user_1',
        'pitch': 'Built 3 production Flutter apps.',
        'portfolioLinks': ['https://github.com/u1'],
        'weeklyHours': '12h',
        'availableDays': ['Sat', 'Sun', 'Tue'],
        'status': 'accepted',
        'createdAt': createdTs,
        'reviewedAt': reviewedTs,
      }, projectPreview: preview);

      expect(item.id, 'app_1');
      expect(item.projectName, 'StudyBuddy AI');
      expect(item.projectDescription, 'Collaborative learning platform');
      expect(item.projectDomain, 'edtech');
      expect(item.projectTechStack, ['Flutter', 'Dart']);
      expect(item.projectImageUrl, 'https://example.com/logo.png');
      expect(item.status, HomeApplicationStatus.accepted);
      expect(item.statusLabel, 'Accepted');
      expect(item.createdAt, DateTime(2026, 12, 5, 9, 30));
      expect(item.reviewedAt, DateTime(2026, 12, 8, 16, 0));
      expect(item.formattedAvailability, '12h/week · Sat, Sun, Tue');
      expect(item.leaderFeedback, isNull);
    });

    test('preserves unknown custom statuses without coercing them', () {
      final item = HomeApplicationModel.fromFirestore('app_2', {
        'projectId': 'p2',
        'projectName': 'Campus Maps',
        'roleTitle': 'UI Designer',
        'applicantId': 'user_1',
        'status': 'withdrawn',
      });

      expect(item.status, HomeApplicationStatus.other);
      expect(item.statusLabel, 'Withdrawn');
    });

    test(
      'project preview falls through empty and invalid legacy image fields',
      () {
        final preview = HomeApplicationModel.projectPreviewFromFirestore('p3', {
          'projectName': 'Uploaded image project',
          'projectImage': '',
          'imageUrl': 'javascript:invalid-image',
          'coverImage': 'https://cdn.example.com/project-cover.png',
        });

        expect(preview.imageUrl, 'https://cdn.example.com/project-cover.png');
      },
    );
  });

  group('HomeSummaryEntity.compose', () {
    test(
      'filters applications by authenticated user and computes accurate counts',
      () {
        final summary = HomeSummaryEntity.compose(
          currentUserId: 'user_1',
          userName: 'Maya',
          userInitials: 'M',
          now: now,
          applications: [
            _app(
              id: 'a1',
              applicantId: 'user_1',
              projectId: 'p1',
              projectName: 'Project One',
              rawStatus: 'pending',
              createdAt: DateTime(2026, 12, 9),
            ),
            _app(
              id: 'a2',
              applicantId: 'user_1',
              projectId: 'p2',
              projectName: 'Project Two',
              rawStatus: 'accepted',
              createdAt: DateTime(2026, 12, 4),
              reviewedAt: DateTime(2026, 12, 10, 10),
            ),
            _app(
              id: 'a3',
              applicantId: 'user_1',
              projectId: 'p3',
              projectName: 'Project Three',
              rawStatus: 'rejected',
              createdAt: DateTime(2026, 12, 3),
              reviewedAt: DateTime(2026, 12, 6),
            ),
            _app(
              id: 'a_other_user',
              applicantId: 'user_2',
              projectId: 'p4',
              projectName: 'Other User Project',
              rawStatus: 'pending',
            ),
          ],
          memberProjects: const [],
          tasksByProject: const {},
          handoffsByProject: const {},
          draftProjects: const [],
        );

        expect(summary.applications.map((a) => a.id), ['a2', 'a1', 'a3']);
        expect(summary.applicationStats.total, 3);
        expect(summary.applicationStats.pending, 1);
        expect(summary.applicationStats.accepted, 1);
        expect(summary.applicationStats.rejected, 1);
        expect(summary.applicationStats.other, 0);
      },
    );

    test(
      'aggregates workspace metrics and excludes archived and other-user tasks',
      () {
        final activeProj = _project(id: 'p1', name: 'T2MNA');
        final draftProj = _project(
          id: 'p_draft',
          name: 'Draft Proj',
          status: 'draft',
          ownerId: 'user_1',
          members: {
            'user_1': const ProjectMemberModel(
              userId: 'user_1',
              role: 'leader',
              leadershipRole: 'leader',
            ),
          },
        );

        final summary = HomeSummaryEntity.compose(
          currentUserId: 'user_1',
          userName: 'Maya',
          userInitials: 'M',
          now: now,
          applications: const [],
          memberProjects: [activeProj, draftProj],
          tasksByProject: {
            'p1': [
              _task(
                id: 't1',
                projectId: 'p1',
                title: 'Overdue open task',
                status: ProjectTaskStatus.inProgress,
                dueDate: DateTime(2026, 12, 8),
              ),
              _task(
                id: 't2',
                projectId: 'p1',
                title: 'Due soon open task',
                status: ProjectTaskStatus.todo,
                dueDate: DateTime(2026, 12, 11),
              ),
              _task(
                id: 't3',
                projectId: 'p1',
                title: 'Completed task',
                status: ProjectTaskStatus.done,
                dueDate: DateTime(2026, 12, 5),
              ),
              _task(
                id: 't4_archived',
                projectId: 'p1',
                title: 'Archived overdue task',
                status: ProjectTaskStatus.todo,
                dueDate: DateTime(2026, 12, 1),
                archivedAt: DateTime(2026, 12, 2),
              ),
              _task(
                id: 't5_other',
                projectId: 'p1',
                title: 'Other user task',
                assigneeId: 'user_2',
                status: ProjectTaskStatus.todo,
                dueDate: DateTime(2026, 12, 1),
              ),
            ],
          },
          handoffsByProject: {
            'p1': [
              WorkspaceHandoff(
                id: 'h1',
                projectId: 'p1',
                initiatorId: 'leader_1',
                receiverId: 'user_1',
                type: WorkspaceHandoffType.responsibilityTransfer,
                title: 'Take over API module',
                description: 'Transfer API ownership',
                status: WorkspaceHandoffStatus.pending,
                relatedTaskIds: const [],
                createdAt: DateTime(2026, 12, 9, 12),
              ),
            ],
          },
          draftProjects: const [
            HomeProjectEntity(
              id: 'p_draft',
              projectName: 'Draft Proj',
              problemStatement: '',
              domainId: 'edtech',
              techStack: [],
              totalOpenSeats: 2,
              activeMembers: 1,
              hoursPerWeek: '8h/w',
              duration: '6 weeks',
              status: 'draft',
            ),
          ],
        );

        expect(summary.workspacePulse.activeProjectsCount, 1);
        expect(summary.workspacePulse.openTasksCount, 2);
        expect(summary.workspacePulse.completedTasksCount, 1);
        expect(summary.workspacePulse.overdueTasksCount, 1);
        expect(summary.workspacePulse.dueSoonTasksCount, 1);

        expect(summary.continueProject, isNotNull);
        expect(summary.continueProject!.workspace.id, 'p1');
        expect(summary.continueProject!.userRoleLabel, 'Flutter Developer');
        expect(summary.continueProject!.isLeader, isFalse);

        // Urgency order: overdueTask (critical) -> pendingHandoff (high) -> dueSoonTask (medium) -> draftProject (normal).
        expect(summary.whatsNextItems.map((e) => e.type).toList(), [
          HomeNextActionType.overdueTask,
          HomeNextActionType.pendingHandoff,
          HomeNextActionType.dueSoonTask,
          HomeNextActionType.draftProject,
        ]);

        expect(summary.contextualSubtitle, contains('overdue'));
        expect(summary.draftProjects.length, 1);
      },
    );

    test('produces empty Home state with positive caught-up subtitle when no records exist', () {
      final summary = HomeSummaryEntity.compose(
        currentUserId: 'user_1',
        userName: 'Maya',
        userInitials: 'M',
        now: now,
        applications: const [],
        memberProjects: const [],
        tasksByProject: const {},
        handoffsByProject: const {},
        draftProjects: const [],
      );

      expect(summary.isCompletelyEmpty, isTrue);
      expect(summary.applicationStats.total, 0);
      expect(summary.workspacePulse.activeProjectsCount, 0);
      expect(summary.whatsNextItems, isEmpty);
      expect(summary.recentActivities, isEmpty);
      expect(summary.continueProject, isNull);
      expect(summary.contextualSubtitle, 'You are all caught up.');
    });

    test(
      'switches Continue Working spotlight to highest-attention project',
      () {
        final projCalm = _project(id: 'p_calm', name: 'Calm Project');
        final projUrgent = _project(
          id: 'p_urgent',
          name: 'Urgent Project',
          ownerId: 'user_1',
          members: {
            'user_1': const ProjectMemberModel(
              userId: 'user_1',
              role: 'leader',
              leadershipRole: 'leader',
            ),
          },
        );

        final summary = HomeSummaryEntity.compose(
          currentUserId: 'user_1',
          userName: 'Maya',
          userInitials: 'M',
          now: now,
          applications: const [],
          memberProjects: [projCalm, projUrgent],
          tasksByProject: {
            'p_calm': [
              _task(
                id: 't1',
                projectId: 'p_calm',
                title: 'Done task',
                status: ProjectTaskStatus.done,
              ),
            ],
            'p_urgent': [
              _task(
                id: 't2',
                projectId: 'p_urgent',
                title: 'Overdue task',
                status: ProjectTaskStatus.inProgress,
                dueDate: DateTime(2026, 12, 8),
              ),
            ],
          },
          handoffsByProject: const {},
          draftProjects: const [],
        );

        expect(summary.continueProject?.workspace.id, 'p_urgent');
        expect(summary.continueProject?.isLeader, isTrue);
        expect(summary.continueProject?.userRoleLabel, 'Leader');
      },
    );

    test('selectFeaturedProjects excludes own, joined, applied, and closed projects and caps at 3', () {
      final candidates = [
        const HomeProjectEntity(
          id: 'own_proj',
          ownerId: 'user_1',
          projectName: 'My Created Project',
          problemStatement: 'Created by user',
          domainId: 'edtech',
          techStack: ['Flutter'],
          totalOpenSeats: 2,
          activeMembers: 1,
          hoursPerWeek: '8h/w',
          duration: '6 weeks',
          status: 'published',
        ),
        const HomeProjectEntity(
          id: 'joined_proj',
          ownerId: 'leader_2',
          projectName: 'Already Joined',
          problemStatement: 'Member already',
          domainId: 'health',
          techStack: ['Flutter'],
          totalOpenSeats: 2,
          activeMembers: 2,
          hoursPerWeek: '8h/w',
          duration: '6 weeks',
          status: 'published',
        ),
        const HomeProjectEntity(
          id: 'applied_proj',
          ownerId: 'leader_3',
          projectName: 'Already Applied',
          problemStatement: 'Submitted app',
          domainId: 'fintech',
          techStack: ['Flutter'],
          totalOpenSeats: 2,
          activeMembers: 2,
          hoursPerWeek: '8h/w',
          duration: '6 weeks',
          status: 'published',
        ),
        const HomeProjectEntity(
          id: 'closed_proj',
          ownerId: 'leader_4',
          projectName: 'Closed Seats',
          problemStatement: 'Full team',
          domainId: 'social',
          techStack: ['Flutter'],
          totalOpenSeats: 0,
          activeMembers: 4,
          hoursPerWeek: '8h/w',
          duration: '6 weeks',
          status: 'published',
          hasExplicitSeatLimit: true,
        ),
        const HomeProjectEntity(
          id: 'elig_low',
          ownerId: 'leader_5',
          projectName: 'Backend Service',
          problemStatement: 'Node API',
          domainId: 'fintech',
          techStack: ['Node.js'],
          totalOpenSeats: 3,
          activeMembers: 2,
          hoursPerWeek: '8h/w',
          duration: '6 weeks',
          status: 'published',
        ),
        const HomeProjectEntity(
          id: 'elig_top',
          ownerId: 'leader_6',
          projectName: 'Flutter Mentor App',
          problemStatement: 'Matches Flutter + Firebase',
          domainId: 'edtech',
          techStack: ['Flutter', 'Firebase'],
          totalOpenSeats: 2,
          activeMembers: 1,
          hoursPerWeek: '10h/w',
          duration: '8 weeks',
          status: 'published',
        ),
        const HomeProjectEntity(
          id: 'elig_mid',
          ownerId: 'leader_7',
          projectName: 'Mobile Tracker',
          problemStatement: 'Matches Flutter',
          domainId: 'health',
          techStack: ['Flutter'],
          totalOpenSeats: 1,
          activeMembers: 1,
          hoursPerWeek: '6h/w',
          duration: '4 weeks',
          status: 'published',
        ),
        const HomeProjectEntity(
          id: 'elig_fourth',
          ownerId: 'leader_8',
          projectName: 'Web Portal',
          problemStatement: 'React portal',
          domainId: 'social',
          techStack: ['React'],
          totalOpenSeats: 1,
          activeMembers: 1,
          hoursPerWeek: '6h/w',
          duration: '4 weeks',
          status: 'published',
        ),
      ];

      final featured = HomeSummaryEntity.selectFeaturedProjects(
        publishedProjects: candidates,
        currentUserId: 'user_1',
        memberProjectIds: const {'joined_proj'},
        appliedProjectIds: const {'applied_proj'},
        userStack: const ['Flutter', 'Firebase'],
        limit: 3,
      );

      expect(featured.length, 3);
      expect(featured.map((p) => p.id).toList(), [
        'elig_low',
        'elig_top',
        'elig_mid',
      ]);
    });
  });
}
