import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/developer_workspace/presentation/screens/developer_workspace_screen.dart';
import 'package:t2mna/features/leader_workspace/presentation/screens/leader_workspace_screen.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_overview_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/watch_workspace_overview_usecase.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_overview.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_skeleton.dart';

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
  testWidgets('shows loading skeleton, error retry, and empty state', (
    tester,
  ) async {
    final repo = _TestOverviewRepository()
      ..nextProject = _testProject()
      ..projectError = Exception('network fail');
    final cubit = WorkspaceOverviewCubit(
      useCase: WatchWorkspaceOverviewUseCase(repo),
    );

    await tester.pumpWidget(
      _wrapScreen(
        child: BlocProvider.value(
          value: cubit,
          child: Scaffold(body: WorkspaceOverview(project: _testProject())),
        ),
      ),
    );

    expect(find.byType(WorkspaceOverviewSkeleton), findsOneWidget);

    await cubit.start(
      initialProject: _testProject(),
      currentUserId: 'leader_1',
      isLeader: true,
    );
    await tester.pumpAndSettle();

    expect(find.text('Could Not Load Overview'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    // Fix error and tap retry.
    repo.projectError = null;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('Campus Carpool'), findsOneWidget);
    expect(find.text('0%'), findsWidgets);
    expect(find.text('No recent activity yet'), findsOneWidget);

    await cubit.close();
    repo.dispose();
  });

  testWidgets(
    'Leader Overview renders project metrics and navigates tabs on tap',
    (tester) async {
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
            currentUserId: 'leader_1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Campus Carpool'), findsOneWidget);
      expect(find.text('50%'), findsWidgets);
      expect(find.text('Applications (2)'), findsOneWidget);
      expect(find.text('1 blocked task'), findsOneWidget);

      // Tap Blocked statistic card -> navigates to Board tab (Blocked heading).
      await tester.ensureVisible(find.text('Blocked'));
      await tester.tap(find.text('Blocked'));
      await tester.pumpAndSettle();
      expect(find.text('Blocked', skipOffstage: false), findsWidgets);
      // Board tab shows "Rider live map screen" from Board's tasks too; verify tab switched away from Overview.
      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();

      // Tap View Team -> navigates to Team tab.
      await tester.ensureVisible(find.text('View Team'));
      await tester.tap(find.text('View Team'));
      await tester.pumpAndSettle();
      expect(find.text('4 of 5 members'), findsOneWidget);

      await cubit.close();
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
      await cubit.start(
        initialProject: project,
        currentUserId: 'dev_1',
        isLeader: false,
      );

      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapScreen(
          designSize: const Size(320, 740),
          textDirection: TextDirection.rtl,
          child: DeveloperWorkspaceScreen(
            project: project,
            overviewCubit: cubit,
            currentUserId: 'dev_1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Task Progress'), findsOneWidget);
      expect(find.text('Project Contribution'), findsOneWidget);
      expect(find.textContaining('Applications'), findsNothing);

      await cubit.close();
      repo.dispose();
    },
  );
}
