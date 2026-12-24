import '../../helpers/empty_chat_test_dependencies.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/developer_workspace/presentation/screens/developer_workspace_screen.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/get_user_data_usecase.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/leader_workspace_usecases.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/leader_workspace_application_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/screens/leader_workspace_screen.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_overview_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/watch_workspace_overview_usecase.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_overview.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_skeleton.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/repositories/task_repository.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';

class _TestOverviewRepository implements WorkspaceOverviewRepository {
  final _projectController =
      StreamController<ProjectWorkspaceModel?>.broadcast();
  final _tasksController =
      StreamController<List<WorkspaceTaskModel>>.broadcast();
  final _appsController = StreamController<int>.broadcast();

  ProjectWorkspaceModel? nextProject;
  List<WorkspaceTaskModel> nextTasks = const [];
  int nextPendingApps = 0;
  Object? projectError;

  @override
  Stream<ProjectWorkspaceModel?> watchProject(String projectId) {
    Future<void>.microtask(() {
      if (projectError != null) {
        _projectController.addError(projectError!);
      } else {
        _projectController.add(nextProject);
      }
    });
    return _projectController.stream;
  }

  @override
  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId) {
    Future<void>.microtask(() {
      _tasksController.add(nextTasks);
    });
    return _tasksController.stream;
  }

  @override
  Stream<int> watchPendingApplicationsCount(String projectId) {
    Future<void>.microtask(() {
      _appsController.add(nextPendingApps);
    });
    return _appsController.stream;
  }

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) async {
    return {
      'leader_1': const UserProfileModel(
        initials: 'SM',
        fullName: 'Sara Mostafa',
        roleAndCity: 'Leader',
        batchTag: '',
        trackTag: 'Product',
        bio: '',
        isVerified: true,
        verificationTitle: 'Verified',
        verificationDate: '',
        projectsCount: 1,
        applicationsCount: 0,
        avgMatchPercentage: 95,
        skills: ['UI/UX'],
        primarySkill: 'UI/UX',
        recentActivities: [],
      ),
      'dev_1': const UserProfileModel(
        initials: 'NA',
        fullName: 'Nour Adel',
        roleAndCity: 'Flutter',
        batchTag: '',
        trackTag: 'Mobile',
        bio: '',
        isVerified: true,
        verificationTitle: 'Verified',
        verificationDate: '',
        projectsCount: 1,
        applicationsCount: 0,
        avgMatchPercentage: 92,
        skills: ['Flutter'],
        primarySkill: 'Flutter',
        recentActivities: [],
      ),
    };
  }

  void dispose() {
    _projectController.close();
    _tasksController.close();
    _appsController.close();
  }
}

class _TestManagementRepository implements WorkspaceManagementRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  }) async => 'https://t2mna.app/invite?projectId=$projectId&inviteId=test';

  @override
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) async {}

  @override
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId) =>
      Stream.value([
        ProjectMemberProfile(
          userId: 'leader_1',
          membership: ProjectMemberModel(
            userId: 'leader_1',
            role: 'leader',
            leadershipRole: 'leader',
            joinedAt: DateTime(2026, 12, 1),
          ),
          leadershipRole: WorkspaceLeadershipRole.leader,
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
        ),
      ]);

  @override
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId) =>
      Stream.value(const []);

  @override
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId) =>
      Stream.value(const []);

  @override
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) async {}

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
  Future<String> createHandoff(WorkspaceHandoff handoff) async => 'h1';

  @override
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  }) async {}

  @override
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) async {}
}

class _TestTaskRepository implements TaskRepository {
  @override
  Stream<List<ProjectTaskModel>> watchTasks(String projectId) =>
      Stream.value(const []);

  @override
  Stream<List<TaskCommentModel>> watchComments(
    String projectId,
    String taskId,
  ) => Stream.value(const []);

  @override
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  ) => Stream.value(const []);

  @override
  Future<String> createTask(ProjectTaskModel task) async => 't1';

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
    String? requestId,
  }) async {}

  @override
  Future<void> archiveTask({
    required String projectId,
    required String taskId,
    required String actorId,
  }) async {}

  @override
  Future<void> reviewSubmission({
    required String projectId,
    required String taskId,
    required String submissionId,
    required String reviewerId,
    required bool approved,
    String? comment,
  }) {
    // TODO: implement reviewSubmission
    throw UnimplementedError();
  }

  @override
  Future<void> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String submissionId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) {
    // TODO: implement submitTaskForReview
    throw UnimplementedError();
  }

  @override
  Future<String> uploadSubmissionAttachment({
    required File file,
    required UploadFileType fileType,
    void Function(double progress)? onProgress,
  }) {
    // TODO: implement uploadSubmissionAttachment
    throw UnimplementedError();
  }

  @override
  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  ) {
    // TODO: implement watchSubmissions
    throw UnimplementedError();
  }
}

class _TestLeaderRepo implements LeaderWorkspaceRepo {
  @override
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  }) => Stream.value(const []);

  @override
  Stream<UserProfileModel> getUserProfile({required String userId}) =>
      const Stream.empty();

  @override
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  }) async {}
}

ProjectWorkspaceModel _testProject() {
  return ProjectWorkspaceModel(
    id: 'proj_1',
    projectName: 'Campus Carpool',
    projectUrl: 't2mna.app/p/carpool',
    problemStatement: 'Daily campus ride sharing for students.',
    domainId: 'transport',
    status: 'published',
    createdByUserId: 'leader_1',
    techStack: const ['Flutter', 'Firebase', 'BLoC'],
    totalOpenSeats: 4,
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
        role: 'leader',
        joinedAt: DateTime(2026, 12, 1),
      ),
      'dev_1': ProjectMemberModel(
        userId: 'dev_1',
        role: 'Flutter Developer',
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

Widget _wrapScreen({
  required Widget child,
  Size designSize = const Size(375, 812),
  TextDirection textDirection = TextDirection.ltr,
}) {
  return ScreenUtilInit(
    designSize: designSize,
    minTextAdapt: true,
    builder: (context, _) {
      return MaterialApp(
        home: Directionality(textDirection: textDirection, child: child),
      );
    },
  );
}

void main() {
  setUp(registerEmptyChatDependencies);
  tearDown(unregisterEmptyChatDependencies);
  testWidgets('shows loading skeleton, error retry, and empty state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final emptyProject = ProjectWorkspaceModel(
      id: 'proj_1',
      projectName: 'Campus Carpool',
      projectUrl: 't2mna.app/p/carpool',
      problemStatement: 'Daily campus ride sharing for students.',
      domainId: 'transport',
      status: 'published',
      createdByUserId: 'leader_1',
      techStack: const ['Flutter', 'Firebase'],
      totalOpenSeats: 4,
      commitment: const ProjectCommitmentModel(
        durationType: 'preset',
        durationWeeks: 8,
        requireExitHandoff: true,
        term: 'learning',
        weeklyHours: 8,
      ),
      members: const {
        'leader_1': ProjectMemberModel(userId: 'leader_1', role: 'leader'),
      },
      requiredRoles: const {},
    );

    final repo = _TestOverviewRepository()
      ..nextProject = emptyProject
      ..projectError = Exception('network fail');
    final cubit = WorkspaceOverviewCubit(
      useCase: WatchWorkspaceOverviewUseCase(repo),
    );

    await tester.pumpWidget(
      _wrapScreen(
        child: BlocProvider.value(
          value: cubit,
          child: Scaffold(body: WorkspaceOverview(project: emptyProject)),
        ),
      ),
    );

    expect(find.byType(WorkspaceOverviewSkeleton), findsOneWidget);

    await cubit.start(
      initialProject: emptyProject,
      currentUserId: 'leader_1',
      isLeader: true,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Could Not Load Overview'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    // Fix error and tap retry.
    repo.projectError = null;
    await tester.tap(find.text('Try Again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('About the project'), findsOneWidget);
    expect(find.text('0%'), findsWidgets);
    await tester.dragUntilVisible(
      find.text('No recent activity yet'),
      find.byType(WorkspaceOverview),
      const Offset(0, -300),
    );
    await tester.pump();
    expect(find.text('No recent activity yet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(cubit.close());
    repo.dispose();
  });

  testWidgets(
    'Leader Overview renders project metrics and navigates tabs on tap',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final project = _testProject();
      final repo = _TestOverviewRepository()
        ..nextProject = project
        ..nextPendingApps = 2
        ..nextTasks = [
          WorkspaceTaskModel(
            id: 't1',
            projectId: 'proj_1',
            title: 'Rider live map screen',
            status: WorkspaceTaskStatus.blocked,
            assigneeId: 'dev_1',
            blockerReason: 'Awaiting Auth API',
            updatedAt: DateTime(2026, 12, 10, 10),
          ),
          WorkspaceTaskModel(
            id: 't2',
            projectId: 'proj_1',
            title: 'Smoke test checklist',
            status: WorkspaceTaskStatus.done,
            assigneeId: 'dev_1',
            completedAt: DateTime(2026, 12, 9, 10),
          ),
        ];

      final cubit = WorkspaceOverviewCubit(
        useCase: WatchWorkspaceOverviewUseCase(repo),
      );
      final workspaceCubit = WorkspaceManagementCubit(
        WorkspaceManagementUseCases(_TestManagementRepository()),
      )..watchWorkspace('proj_1');
      final taskCubit = TaskCubit(TaskUseCases(_TestTaskRepository()));
      final leaderRepo = _TestLeaderRepo();
      final applicationCubit = LeaderWorkspaceApplicationCubit(
        usecases: LeaderWorkspaceUsecases(leaderRepo),
      )..getApplications(projectId: 'proj_1');

      await cubit.start(
        initialProject: project,
        currentUserId: 'leader_1',
        isLeader: true,
      );

      await tester.pumpWidget(
        _wrapScreen(
          child: LeaderWorkspaceScreen(
            project: project,
            overviewCubit: cubit,
            workspaceCubit: workspaceCubit,
            taskCubit: taskCubit,
            applicationCubit: applicationCubit,
            profileCubitBuilder: () =>
                UserProfileCubit(useCase: GetUserProfileUseCase(leaderRepo)),
            currentUserId: 'leader_1',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.text('Campus Carpool'), findsWidgets);
      expect(find.text('50%'), findsWidgets);
      await tester.dragUntilVisible(
        find.text('Applications (2)'),
        find.byType(WorkspaceOverview),
        const Offset(0, -300),
      );
      await tester.pump();
      expect(find.text('Applications (2)'), findsOneWidget);

      // Tap View Team -> navigates to Team tab.
      await tester.dragUntilVisible(
        find.text('View Team'),
        find.byType(WorkspaceOverview),
        const Offset(0, -200),
      );
      await tester.tap(find.text('View Team'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Flutter Developer'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      unawaited(applicationCubit.close());
      unawaited(cubit.close());
      unawaited(workspaceCubit.close());
      unawaited(taskCubit.close());
      repo.dispose();
    },
  );

  testWidgets(
    'Developer Overview hides Applications shortcut and supports RTL without overflow',
    (tester) async {
      final project = _testProject();
      final repo = _TestOverviewRepository()
        ..nextProject = project
        ..nextPendingApps = 5
        ..nextTasks = [
          WorkspaceTaskModel(
            id: 't1',
            projectId: 'proj_1',
            title: 'Build Onboarding UI',
            status: WorkspaceTaskStatus.done,
            assigneeId: 'dev_1',
            completedAt: DateTime(2026, 12, 9, 10),
          ),
          WorkspaceTaskModel(
            id: 't2',
            projectId: 'proj_1',
            title: 'Other Dev Task',
            status: WorkspaceTaskStatus.todo,
            assigneeId: 'dev_2',
            createdAt: DateTime(2026, 12, 8, 10),
          ),
        ];

      final cubit = WorkspaceOverviewCubit(
        useCase: WatchWorkspaceOverviewUseCase(repo),
      );
      final workspaceCubit = WorkspaceManagementCubit(
        WorkspaceManagementUseCases(_TestManagementRepository()),
      )..watchWorkspace('proj_1');
      final taskCubit = TaskCubit(TaskUseCases(_TestTaskRepository()));
      await cubit.start(
        initialProject: project,
        currentUserId: 'dev_1',
        isLeader: false,
      );

      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        _wrapScreen(
          designSize: const Size(320, 740),
          textDirection: TextDirection.rtl,
          child: DeveloperWorkspaceScreen(
            project: project,
            overviewCubit: cubit,
            workspaceCubit: workspaceCubit,
            taskCubit: taskCubit,
            currentUserId: 'dev_1',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      await tester.drag(find.byType(WorkspaceOverview), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Your Task Progress'), findsOneWidget);
      expect(find.text('Project Contribution'), findsOneWidget);
      expect(find.textContaining('Applications'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();

      unawaited(cubit.close());
      unawaited(workspaceCubit.close());
      unawaited(taskCubit.close());
      repo.dispose();
    },
  );
}
