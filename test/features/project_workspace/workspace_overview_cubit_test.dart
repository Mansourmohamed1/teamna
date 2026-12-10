import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_overview_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/watch_workspace_overview_usecase.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';

class _FakeWorkspaceOverviewRepository implements WorkspaceOverviewRepository {
  StreamController<ProjectWorkspaceModel?> projectController =
      StreamController<ProjectWorkspaceModel?>.broadcast();
  StreamController<List<WorkspaceTaskModel>> tasksController =
      StreamController<List<WorkspaceTaskModel>>.broadcast();
  StreamController<int> appsController = StreamController<int>.broadcast();

  bool watchedApplications = false;
  int profileFetchCalls = 0;

  void resetControllers() {
    projectController.close();
    tasksController.close();
    appsController.close();
    projectController = StreamController<ProjectWorkspaceModel?>.broadcast();
    tasksController = StreamController<List<WorkspaceTaskModel>>.broadcast();
    appsController = StreamController<int>.broadcast();
  }

  @override
  Stream<ProjectWorkspaceModel?> watchProject(String projectId) =>
      projectController.stream;

  @override
  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId) =>
      tasksController.stream;

  @override
  Stream<int> watchPendingApplicationsCount(String projectId) {
    watchedApplications = true;
    return appsController.stream;
  }

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) async {
    profileFetchCalls++;
    return {
      for (final id in userIds)
        id: UserProfileModel(
          initials: id.substring(0, 1).toUpperCase(),
          fullName: 'User $id',
          roleAndCity: 'Dev',
          batchTag: '',
          trackTag: 'Flutter',
          bio: '',
          isVerified: true,
          verificationTitle: 'Verified',
          verificationDate: '',
          projectsCount: 1,
          applicationsCount: 0,
          avgMatchPercentage: 90,
          skills: const ['Flutter'],
          primarySkill: 'Flutter',
          recentActivities: const [],
        ),
    };
  }
}

ProjectWorkspaceModel _sampleProject() {
  return ProjectWorkspaceModel(
    id: 'proj_1',
    projectName: 'T2MNA App',
    projectUrl: 't2mna.app/p/t2mna',
    problemStatement: 'Real-time team collaboration.',
    domainId: 'edtech',
    status: 'published',
    createdByUserId: 'leader_1',
    techStack: const ['Flutter', 'Firebase'],
    totalOpenSeats: 3,
    commitment: const ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: 6,
      requireExitHandoff: false,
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
    requiredRoles: const {},
  );
}

void main() {
  late _FakeWorkspaceOverviewRepository repository;
  late WorkspaceOverviewCubit cubit;

  setUp(() {
    repository = _FakeWorkspaceOverviewRepository();
    cubit = WorkspaceOverviewCubit(
      useCase: WatchWorkspaceOverviewUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test(
    'leader flow loads real tasks, profiles, and pending applications',
    () async {
      final project = _sampleProject();
      await cubit.start(
        initialProject: project,
        currentUserId: 'leader_1',
        isLeader: true,
      );

      expect(cubit.state, isA<WorkspaceOverviewLoading>());
      expect(repository.watchedApplications, isTrue);

      repository.projectController.add(project);
      repository.appsController.add(4);
      repository.tasksController.add([
        WorkspaceTaskModel(
          id: 't1',
          projectId: 'proj_1',
          title: 'Task 1',
          status: WorkspaceTaskStatus.done,
          assigneeId: 'dev_1',
          completedAt: DateTime(2026, 12, 9),
        ),
      ]);

      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(cubit.state, isA<WorkspaceOverviewLoaded>());
      final loaded = cubit.state as WorkspaceOverviewLoaded;
      expect(loaded.summary.completionPercentage, 100.0);
      expect(loaded.summary.pendingApplicationsCount, 4);
      expect(loaded.summary.members.length, 2);
      expect(repository.profileFetchCalls, 1);
    },
  );

  test('developer flow never subscribes to applications stream', () async {
    final project = _sampleProject();
    await cubit.start(
      initialProject: project,
      currentUserId: 'dev_1',
      isLeader: false,
    );

    expect(repository.watchedApplications, isFalse);

    repository.projectController.add(project);
    repository.tasksController.add([
      WorkspaceTaskModel(
        id: 't1',
        projectId: 'proj_1',
        title: 'Assigned Task',
        status: WorkspaceTaskStatus.inProgress,
        assigneeId: 'dev_1',
      ),
    ]);

    await Future<void>.delayed(const Duration(milliseconds: 20));
    final loaded = cubit.state as WorkspaceOverviewLoaded;
    expect(loaded.summary.isLeader, isFalse);
    expect(loaded.summary.pendingApplicationsCount, 0);
    expect(loaded.summary.inProgressCount, 1);
  });

  test('emits missing state when project stream emits null', () async {
    final project = _sampleProject();
    await cubit.start(
      initialProject: project,
      currentUserId: 'leader_1',
      isLeader: true,
    );

    repository.projectController.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cubit.state, isA<WorkspaceOverviewMissing>());
  });

  test('emits error state on primary project error and degrades gracefully on task-only error', () async {
    final project = _sampleProject();
    await cubit.start(
      initialProject: project,
      currentUserId: 'leader_1',
      isLeader: true,
    );

    repository.projectController.addError(Exception('boom'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state, isA<WorkspaceOverviewError>());

    repository.resetControllers();
    final refreshFuture = cubit.refresh();
    repository.projectController.add(project);
    repository.tasksController.addError(Exception('tasks unavailable'));
    await refreshFuture;

    expect(cubit.state, isA<WorkspaceOverviewLoaded>());
    final loaded = cubit.state as WorkspaceOverviewLoaded;
    expect(loaded.tasksErrorMessage, isNotNull);
    expect(loaded.summary.project.projectName, 'T2MNA App');
  });
}
