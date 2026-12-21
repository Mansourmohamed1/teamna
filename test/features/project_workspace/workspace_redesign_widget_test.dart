import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/get_user_data_usecase.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/leader_workspace_usecases.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/leader_workspace_application_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/views/leader_applicants_view.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/project_workspace_cubit_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/project_workspace_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_settings_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_handoffs.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_team.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/repositories/task_repository.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_board_screen.dart';

class _FakeProjectWorkspaceRepo implements ProjectWorkspaceRepo {
  final controller = StreamController<List<ProjectWorkspaceModel>>.broadcast();
  Map<String, UserProfileModel> profiles = const {};
  Map<String, WorkspaceProjectTaskStats> stats = const {};

  @override
  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId) =>
      controller.stream;

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) async => profiles;

  @override
  Future<Map<String, WorkspaceProjectTaskStats>> getProjectsTaskStats(
    List<String> projectIds,
  ) async => stats;

  void dispose() => controller.close();
}

class _FakeWorkspaceManagementRepo implements WorkspaceManagementRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  final membersCtrl = StreamController<List<ProjectMemberProfile>>.broadcast();
  final appsCtrl =
      StreamController<List<ProjectApplicationModel>>.broadcast();
  final handoffsCtrl = StreamController<List<WorkspaceHandoff>>.broadcast();

  Map<String, dynamic>? lastProjectUpdate;
  WorkspaceHandoff? lastCreatedHandoff;
  WorkspaceHandoffStatus? lastHandoffResponse;

  @override
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
  }) async => 'https://t2mna.app/invite?projectId=$projectId&inviteId=test';

  @override
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) async {}

  @override
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId) =>
      membersCtrl.stream;

  @override
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId) =>
      appsCtrl.stream;

  @override
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId) =>
      handoffsCtrl.stream;

  @override
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) async {
    lastProjectUpdate = changes;
  }

  @override
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  }) async {}

  @override
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) async {}

  @override
  Future<String> createHandoff(WorkspaceHandoff handoff) async {
    lastCreatedHandoff = handoff;
    return 'handoff-new';
  }

  @override
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  }) async {
    lastHandoffResponse = status;
  }

  @override
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) async {}

  void dispose() {
    membersCtrl.close();
    appsCtrl.close();
    handoffsCtrl.close();
  }
}

class _FakeTaskRepo implements TaskRepository {
  final tasksCtrl = StreamController<List<ProjectTaskModel>>.broadcast();
  final commentsCtrl = StreamController<List<TaskCommentModel>>.broadcast();
  final activityCtrl = StreamController<List<TaskActivityModel>>.broadcast();
  ProjectTaskModel? lastCreatedTask;

  @override
  Stream<List<ProjectTaskModel>> watchTasks(String projectId) =>
      tasksCtrl.stream;

  @override
  Stream<List<TaskCommentModel>> watchComments(
    String projectId,
    String taskId,
  ) => commentsCtrl.stream;

  @override
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  ) => activityCtrl.stream;

  @override
  Future<String> createTask(ProjectTaskModel task) async {
    lastCreatedTask = task;
    return 'task-new';
  }

  @override
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) async {}

  @override
  Future<void> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) async {}

  @override
  Future<void> updateTask({
    required ProjectTaskModel task,
    required String actorId,
  }) async {}

  @override
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
  }) async {}

  @override
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  }) async {}

  void dispose() {
    tasksCtrl.close();
    commentsCtrl.close();
    activityCtrl.close();
  }

  @override
  Future<void> reviewSubmission({required String projectId, required String taskId, required String submissionId, required String reviewerId, required bool approved, String? comment}) {
    // TODO: implement reviewSubmission
    throw UnimplementedError();
  }

  @override
  Future<void> submitTaskForReview({required String projectId, required String taskId, required String userId, required String notes, required List<TaskAttachmentModel> attachments}) {
    // TODO: implement submitTaskForReview
    throw UnimplementedError();
  }

  @override
  Future<String> uploadSubmissionAttachment({required File file, required UploadFileType fileType, void Function(double progress)? onProgress}) {
    // TODO: implement uploadSubmissionAttachment
    throw UnimplementedError();
  }

  @override
  Stream<List<TaskSubmissionModel>> watchSubmissions(String projectId, String taskId) {
    // TODO: implement watchSubmissions
    throw UnimplementedError();
  }
}

class _FakeLeaderRepo implements LeaderWorkspaceRepo {
  final appsCtrl = StreamController<List<ProjectApplicationModel>>.broadcast();
  final Map<String, UserProfileModel> profiles = {};
  bool? lastAcceptedDecision;

  @override
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  }) => appsCtrl.stream;

  @override
  Stream<UserProfileModel> getUserProfile({required String userId}) {
    final profile = profiles[userId];
    if (profile == null) return const Stream.empty();
    return Stream.value(profile);
  }

  @override
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  }) async {
    lastAcceptedDecision = accepted;
  }

  void dispose() => appsCtrl.close();
}

ProjectWorkspaceModel _sampleProject({
  String id = 'proj_1',
  String name = 'Campus Carpool',
  String createdByUserId = 'leader_1',
  bool leaderIsMemberOnly = false,
}) {
  return ProjectWorkspaceModel(
    id: id,
    projectName: name,
    projectUrl: 'https://t2mna.app/p/carpool',
    problemStatement: 'Daily campus ride sharing for university students.',
    domainId: 'transport',
    status: 'published',
    createdByUserId: createdByUserId,
    techStack: const ['Flutter', 'Firebase', 'BLoC'],
    totalOpenSeats: 2,
    commitment: const ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: 8,
      requireExitHandoff: true,
      term: 'learning',
      weeklyHours: 8,
    ),
    members: {
      'leader_1': ProjectMemberModel(
        userId: 'leader_1',
        role: leaderIsMemberOnly ? 'Flutter Developer' : 'leader',
        leadershipRole: leaderIsMemberOnly ? 'member' : 'leader',
        joinedAt: DateTime(2026, 12, 1),
      ),
      'dev_1': ProjectMemberModel(
        userId: 'dev_1',
        role: 'Flutter Developer',
        leadershipRole: 'member',
        joinedAt: DateTime(2026, 12, 2),
      ),
    },
    requiredRoles: const {
      'flutter_developer': ProjectRequiredRoleModel(
        category: 'mobile',
        filledSeats: 1,
        subtitle: 'Flutter · Dart',
        title: 'Flutter Developer',
        totalSeats: 2,
      ),
    },
  );
}

List<ProjectMemberProfile> _sampleMembers() => [
  ProjectMemberProfile(
    userId: 'leader_1',
    membership: ProjectMemberModel(
      userId: 'leader_1',
      role: 'leader',
      leadershipRole: 'leader',
      joinedAt: DateTime(2026, 12, 1),
    ),
    leadershipRole: WorkspaceLeadershipRole.leader,
    profile: const UserProfileModel(
      initials: 'SM',
      fullName: 'Sara Mostafa',
      roleAndCity: 'Product Lead · Cairo',
      batchTag: 'Batch 12',
      trackTag: 'Product',
      bio: 'Building collaborative student platforms.',
      isVerified: true,
      verificationTitle: 'Verified',
      verificationDate: '',
      projectsCount: 2,
      applicationsCount: 0,
      avgMatchPercentage: 95,
      skills: ['Product', 'Figma'],
      primarySkill: 'Product',
      recentActivities: [],
      githubUrl: 'https://github.com/sara',
    ),
  ),
  ProjectMemberProfile(
    userId: 'dev_1',
    membership: ProjectMemberModel(
      userId: 'dev_1',
      role: 'Flutter Developer',
      leadershipRole: 'member',
      joinedAt: DateTime(2026, 12, 2),
    ),
    leadershipRole: WorkspaceLeadershipRole.member,
    profile: const UserProfileModel(
      initials: 'NA',
      fullName: 'Nour Adel',
      roleAndCity: 'Flutter Engineer · Alexandria',
      batchTag: 'Batch 12',
      trackTag: 'Mobile',
      bio: 'Clean architecture and Flutter animations enthusiast.',
      isVerified: true,
      verificationTitle: 'Verified',
      verificationDate: '',
      projectsCount: 1,
      applicationsCount: 0,
      avgMatchPercentage: 92,
      skills: ['Flutter', 'Dart', 'BLoC'],
      primarySkill: 'Flutter',
      recentActivities: [],
      githubUrl: 'https://github.com/nour',
    ),
  ),
];

Widget _wrap({
  required Widget child,
  Size size = const Size(375, 812),
  TextDirection direction = TextDirection.ltr,
}) {
  return ScreenUtilInit(
    designSize: size,
    minTextAdapt: true,
    builder: (_, _) => MaterialApp(
      home: Directionality(textDirection: direction, child: child),
    ),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets(
    'ProjectWorkspaceScreen shows skeleton, project cards with real task progress, and filters',
    (tester) async {
      _setViewport(tester, const Size(375, 812));
      final repo = _FakeProjectWorkspaceRepo()
        ..profiles = {
          'leader_1': _sampleMembers().first.profile!,
          'dev_1': _sampleMembers().last.profile!,
        }
        ..stats = {
          'proj_1': const WorkspaceProjectTaskStats(
            totalActiveTasks: 4,
            completedTasks: 2,
          ),
        };
      final cubit = ProjectWorkspaceCubitCubit(ProjectWorkspaceUsecase(repo));
      cubit.watchMyProjects('leader_1');

      await tester.pumpWidget(
        _wrap(
          child: ProjectWorkspaceScreen(
            cubit: cubit,
            currentUserId: 'leader_1',
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(WorkspaceLoadingSkeleton), findsOneWidget);

      repo.controller.add([
        _sampleProject(id: 'proj_1', name: 'Campus Carpool'),
        _sampleProject(
          id: 'proj_2',
          name: 'Study Buddy',
          createdByUserId: 'other_leader',
          leaderIsMemberOnly: true,
        ),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Campus Carpool'), findsOneWidget);
      expect(find.text('2 of 4 tasks done'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Study Buddy'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Study Buddy'), findsOneWidget);

      await tester.tap(find.text('Leading'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Campus Carpool'), findsOneWidget);
      expect(find.text('Study Buddy'), findsNothing);

      await cubit.close();
      repo.dispose();
    },
  );

  testWidgets(
    'WorkspaceTeam opens MemberDetailsScreen with real task contribution and hides leader controls from developers',
    (tester) async {
      _setViewport(tester, const Size(375, 812));
      final mgmtRepo = _FakeWorkspaceManagementRepo();
      final mgmtCubit = WorkspaceManagementCubit(
        WorkspaceManagementUseCases(mgmtRepo),
      )..watchWorkspace('proj_1');
      final project = _sampleProject();
      final tasks = [
        const ProjectTaskModel(
          id: 't1',
          projectId: 'proj_1',
          title: 'Build auth flow',
          description: '',
          type: ProjectTaskType.feature,
          priority: ProjectTaskPriority.high,
          status: ProjectTaskStatus.done,
          reporterId: 'leader_1',
          assigneeId: 'dev_1',
          createdAt: null,
          updatedAt: null,
        ),
      ];

      await tester.pumpWidget(
        _wrap(
          child: BlocProvider.value(
            value: mgmtCubit,
            child: Scaffold(
              body: WorkspaceTeam(
                project: project,
                showManagementActions: false,
                currentUserId: 'dev_1',
                projectTasks: tasks,
              ),
            ),
          ),
        ),
      );

      mgmtRepo.membersCtrl.add(_sampleMembers());
      await tester.pumpAndSettle();

      expect(find.text('Sara Mostafa'), findsOneWidget);
      expect(find.text('Nour Adel'), findsOneWidget);
      expect(find.text('Leader Admin'), findsNothing);

      await tester.tap(find.text('Nour Adel'));
      await tester.pumpAndSettle();

      expect(find.text('Member Profile'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Project Contribution'), 200);
      expect(find.text('Project Contribution'), findsOneWidget);
      expect(find.text('Manage Co-leader Access'), findsNothing);
      expect(find.text('Remove from Project'), findsNothing);

      await mgmtCubit.close();
      mgmtRepo.dispose();
    },
  );

  testWidgets(
    'LeaderApplicantsView supports All/Pending/Accepted/Rejected filters and opens ApplicantDetailsScreen',
    (tester) async {
      _setViewport(tester, const Size(375, 812));
      final leaderRepo = _FakeLeaderRepo();
      leaderRepo.profiles['app_user_1'] = _sampleMembers().last.profile!;
      final appCubit = LeaderWorkspaceApplicationCubit(
        usecases: LeaderWorkspaceUsecases(leaderRepo),
      )..getApplications(projectId: 'proj_1');

      await tester.pumpWidget(
        _wrap(
          child: Scaffold(
            body: LeaderApplicantsView(
              project: _sampleProject(),
              canManageApplications: true,
              applicationCubit: appCubit,
              profileCubitBuilder: () => UserProfileCubit(
                useCase: GetUserProfileUseCase(leaderRepo),
              ),
            ),
          ),
        ),
      );

      leaderRepo.appsCtrl.add([
        ProjectApplicationModel(
          id: 'app_1',
          applicantId: 'app_user_1',
          availableDays: const ['Sat', 'Sun'],
          createdAt: DateTime(2026, 12, 5),
          pitch: 'Excited to build the mobile app!',
          portfolioLinks: const ['https://portfolio.dev/nour'],
          projectId: 'proj_1',
          projectName: 'Campus Carpool',
          roleTitle: 'Flutter Developer',
          status: 'pending',
          weeklyHours: '8h',
        ),
        ProjectApplicationModel(
          id: 'app_2',
          applicantId: '',
          availableDays: const ['Mon'],
          createdAt: DateTime(2026, 12, 4),
          pitch: 'I love QA.',
          portfolioLinks: const [],
          projectId: 'proj_1',
          projectName: 'Campus Carpool',
          roleTitle: 'Flutter Developer',
          status: 'accepted',
          weeklyHours: '6h',
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Excited to build the mobile app!'), findsOneWidget);

      await tester.ensureVisible(find.text('Accepted').first);
      await tester.tap(find.text('Accepted').first);
      await tester.pumpAndSettle();
      expect(find.text('I love QA.'), findsOneWidget);
      expect(find.text('Excited to build the mobile app!'), findsNothing);

      await tester.tap(find.text('Pending').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excited to build the mobile app!'));
      await tester.pumpAndSettle();

      expect(find.text('Applicant Profile'), findsOneWidget);
      expect(find.text('Project Pitch'), findsOneWidget);

      await appCubit.close();
      leaderRepo.dispose();
    },
  );

  testWidgets(
    'TaskBoardScreen scopes developer tasks, opens Create Task form with custom selectors, and validates empty title',
    (tester) async {
      _setViewport(tester, const Size(375, 812));
      final taskRepo = _FakeTaskRepo();
      final taskCubit = TaskCubit(TaskUseCases(taskRepo));
      final project = _sampleProject();

      await tester.pumpWidget(
        _wrap(
          child: Scaffold(
            body: TaskBoardScreen(
              project: project,
              cubit: taskCubit,
              embedded: true,
              members: _sampleMembers(),
              currentUserId: 'leader_1',
            ),
          ),
        ),
      );

      taskRepo.tasksCtrl.add([
        ProjectTaskModel(
          id: 't1',
          projectId: 'proj_1',
          title: 'Setup CI pipeline',
          description: 'Configure GitHub Actions',
          type: ProjectTaskType.task,
          priority: ProjectTaskPriority.urgent,
          status: ProjectTaskStatus.blocked,
          reporterId: 'leader_1',
          assigneeId: 'dev_1',
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 2),
          dueDate: DateTime(2020, 1, 1),
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Setup CI pipeline'), findsOneWidget);
      expect(find.text('New Task'), findsOneWidget);

      await tester.tap(find.text('New Task'));
      await tester.pumpAndSettle();

      expect(find.text('Create Task'), findsWidgets);
      await tester.tap(find.text('Create Task').last);
      await tester.pumpAndSettle();
      expect(find.text('Please add a task title to continue.'), findsOneWidget);

      await taskCubit.close();
      taskRepo.dispose();
    },
  );

  testWidgets(
    'WorkspaceHandoffs and ProjectSettingsScreen support RTL narrow screens cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mgmtRepo = _FakeWorkspaceManagementRepo();
      final mgmtCubit = WorkspaceManagementCubit(
        WorkspaceManagementUseCases(mgmtRepo),
      )..watchWorkspace('proj_1');
      final taskRepo = _FakeTaskRepo();
      final taskCubit = TaskCubit(TaskUseCases(taskRepo))..watchTasks('proj_1');
      final project = _sampleProject();

      await tester.pumpWidget(
        _wrap(
          size: const Size(320, 740),
          direction: TextDirection.rtl,
          child: BlocProvider.value(
            value: mgmtCubit,
            child: Scaffold(
              body: WorkspaceHandoffs(
                project: project,
                taskCubit: taskCubit,
                isLeader: true,
                currentUserId: 'leader_1',
              ),
            ),
          ),
        ),
      );

      mgmtRepo.membersCtrl.add(_sampleMembers());
      mgmtRepo.handoffsCtrl.add([
        WorkspaceHandoff(
          id: 'h1',
          projectId: 'proj_1',
          initiatorId: 'dev_1',
          receiverId: 'leader_1',
          type: WorkspaceHandoffType.leaveProject,
          title: 'Leaving after sprint 1',
          description: 'Completed onboarding screens and pushed PR.',
          status: WorkspaceHandoffStatus.pending,
          relatedTaskIds: const ['t1'],
          createdAt: DateTime(2026, 12, 9),
        ),
      ]);
      taskRepo.tasksCtrl.add(const [
        ProjectTaskModel(
          id: 't1',
          projectId: 'proj_1',
          title: 'Onboarding UI',
          description: '',
          type: ProjectTaskType.feature,
          priority: ProjectTaskPriority.medium,
          status: ProjectTaskStatus.inProgress,
          reporterId: 'leader_1',
          assigneeId: 'dev_1',
          createdAt: null,
          updatedAt: null,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text('Leaving after sprint 1'), findsOneWidget);
      await tester.tap(find.text('Leaving after sprint 1'));
      await tester.pumpAndSettle();
      expect(find.text('Handoff Details'), findsOneWidget);
      expect(find.text('Onboarding UI'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          size: const Size(320, 740),
          direction: TextDirection.rtl,
          child: BlocProvider.value(
            value: mgmtCubit,
            child: ProjectSettingsScreen(
              project: project,
              isLeader: false,
              currentUserId: 'dev_1',
              onOpenHandoffs: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project Settings'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Request to Leave Project'),
        200,
      );
      expect(find.text('Request to Leave Project'), findsOneWidget);

      await taskCubit.close();
      await mgmtCubit.close();
      mgmtRepo.dispose();
      taskRepo.dispose();
    },
  );
}
