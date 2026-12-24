import 'dart:async';

import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/domain/repositories/home_repository_interface.dart';
import 'package:t2mna/features/home/domain/usecases/get_home_data_usecase.dart';
import 'package:t2mna/features/home/domain/usecases/publish_draft_usecase.dart';
import 'package:t2mna/features/home/domain/usecases/resolve_application_workspace_usecase.dart';
import 'package:t2mna/features/home/domain/usecases/watch_application_detail_usecase.dart';
import 'package:t2mna/features/home/presentation/cubit/application_detail_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
import 'package:t2mna/features/home/presentation/widgets/home_skeleton.dart';
import 'package:t2mna/features/home/presentation/widgets/home_application_card.dart';
import 'package:t2mna/features/home/presentation/widgets/home_view.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

class _FakeUnreadCount extends Fake
    implements WatchUnreadNotificationCountUseCase {
  @override
  Stream<int> call() => Stream.value(0);
}

class _FakeHomeRepository implements HomeRepositoryInterface {
  StreamController<HomeSummaryEntity> homeController =
      StreamController<HomeSummaryEntity>.broadcast();
  StreamController<HomeApplicationItem?> appController =
      StreamController<HomeApplicationItem?>.broadcast();

  ApplicationWorkspaceResolution nextResolution =
      const ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.membershipMissing,
        message: 'Membership missing.',
      );

  int watchHomeCalls = 0;

  void resetHomeStream() {
    homeController.close();
    homeController = StreamController<HomeSummaryEntity>.broadcast();
  }

  @override
  Stream<HomeSummaryEntity> watchHomeData() {
    watchHomeCalls++;
    return homeController.stream;
  }

  @override
  Stream<HomeApplicationItem?> watchApplication(String applicationId) =>
      appController.stream;

  @override
  Future<ApplicationWorkspaceResolution> resolveApplicationWorkspace(
    String projectId,
  ) async => nextResolution;

  @override
  Future<void> publishDraft(String projectId) async {}
}

ProjectWorkspaceModel _sampleProject({
  String id = 'proj_1',
  String name = 'Smart Campus',
  String ownerId = 'leader_1',
}) {
  return ProjectWorkspaceModel(
    id: id,
    projectName: name,
    projectUrl: 't2mna.app/p/$id',
    problemStatement: 'Building smart campus navigation.',
    domainId: 'edtech',
    status: 'published',
    createdByUserId: ownerId,
    createdAt: DateTime(2026, 12, 1),
    techStack: const ['Flutter', 'Firebase'],
    totalOpenSeats: 2,
    commitment: const ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: 8,
      requireExitHandoff: true,
      term: 'learning',
      weeklyHours: 10,
    ),
    members: {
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
        joinedAt: DateTime(2026, 12, 3),
      ),
    },
    requiredRoles: const {},
  );
}

HomeApplicationItem _sampleApp({
  String id = 'app_1',
  String status = 'pending',
  DateTime? reviewedAt,
}) {
  return HomeApplicationItem(
    id: id,
    projectId: 'proj_1',
    projectName: 'Smart Campus',
    projectDescription: 'Building smart campus navigation.',
    projectDomain: 'edtech',
    projectTechStack: const ['Flutter', 'Firebase'],
    roleTitle: 'Flutter Developer',
    applicantId: 'user_1',
    pitch: 'I built two Flutter apps with BLoC.',
    portfolioLinks: const ['https://github.com/maya'],
    weeklyHours: '10h',
    availableDays: const ['Sat', 'Sun'],
    rawStatus: status,
    status: HomeApplicationItem.parseStatus(status),
    createdAt: DateTime(2026, 12, 5, 10, 0),
    reviewedAt: reviewedAt,
  );
}

HomeSummaryEntity _sampleSummary({
  String userName = 'Maya Ali',
  List<HomeApplicationItem>? apps,
  bool includeActiveProject = true,
  List<HomeProjectEntity> publishedProjects = const [],
}) {
  final project = _sampleProject();
  return HomeSummaryEntity.compose(
    currentUserId: 'user_1',
    userName: userName,
    userInitials: 'MA',
    applications: apps ?? [_sampleApp(status: 'pending')],
    memberProjects: includeActiveProject ? [project] : const [],
    publishedProjects: publishedProjects,
    tasksByProject: includeActiveProject
        ? {
            'proj_1': [
              ProjectTaskModel(
                id: 't1',
                projectId: 'proj_1',
                title: 'Implement home command center',
                description: '',
                type: ProjectTaskType.feature,
                priority: ProjectTaskPriority.high,
                status: ProjectTaskStatus.inProgress,
                reporterId: 'leader_1',
                assigneeId: 'user_1',
                createdAt: DateTime(2026, 12, 6),
                updatedAt: DateTime(2026, 12, 9),
                dueDate: DateTime.now().add(const Duration(days: 1)),
              ),
            ],
          }
        : const {},
    handoffsByProject: const {},
    draftProjects: const [],
  );
}

Widget _wrapWithApp({
  required Widget home,
  RouteFactory? onGenerateRoute,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => Directionality(
      textDirection: textDirection,
      child: MaterialApp(onGenerateRoute: onGenerateRoute, home: home),
    ),
  );
}

void main() {
  group('HomeCubit & ApplicationDetailCubit', () {
    late _FakeHomeRepository repo;
    late HomeCubit homeCubit;
    late ApplicationDetailCubit detailCubit;

    setUp(() {
      repo = _FakeHomeRepository();
      homeCubit = HomeCubit(
        GetHomeDataUseCase(repo),
        PublishDraftUseCase(repo),
      );
      detailCubit = ApplicationDetailCubit(
        WatchApplicationDetailUseCase(repo),
        ResolveApplicationWorkspaceUseCase(repo),
      );
    });

    tearDown(() async {
      await homeCubit.close();
      await detailCubit.close();
    });

    test(
      'updates Home automatically when leader changes application status',
      () async {
        homeCubit.loadHomeData();
        expect(homeCubit.state, isA<HomeLoading>());

        repo.homeController.add(
          _sampleSummary(apps: [_sampleApp(status: 'pending')]),
        );
        await pumpEventQueue();

        expect(homeCubit.state, isA<HomeLoaded>());
        var loaded = homeCubit.state as HomeLoaded;
        expect(loaded.summary.applicationStats.pending, 1);
        expect(loaded.summary.applicationStats.accepted, 0);

        // Leader accepts application in real time.
        repo.homeController.add(
          _sampleSummary(
            apps: [
              _sampleApp(
                status: 'accepted',
                reviewedAt: DateTime(2026, 12, 10, 12),
              ),
            ],
          ),
        );
        await pumpEventQueue();

        loaded = homeCubit.state as HomeLoaded;
        expect(loaded.summary.applicationStats.pending, 0);
        expect(loaded.summary.applicationStats.accepted, 1);
      },
    );

    test('filters applications by selected status chip', () async {
      homeCubit.loadHomeData();
      repo.homeController.add(
        _sampleSummary(
          apps: [
            _sampleApp(id: 'a1', status: 'pending'),
            _sampleApp(id: 'a2', status: 'accepted'),
            _sampleApp(id: 'a3', status: 'rejected'),
          ],
        ),
      );
      await pumpEventQueue();

      homeCubit.selectApplicationFilter(HomeApplicationFilter.accepted);
      final loaded = homeCubit.state as HomeLoaded;
      expect(loaded.filteredApplications.length, 1);
      expect(loaded.filteredApplications.first.id, 'a2');
    });

    test('handles stream errors and retries cleanly', () async {
      homeCubit.loadHomeData();
      repo.homeController.addError(Exception('Network error'));
      await pumpEventQueue();

      expect(homeCubit.state, isA<HomeError>());

      repo.resetHomeStream();
      homeCubit.loadHomeData();
      repo.homeController.add(_sampleSummary());
      await pumpEventQueue();

      expect(homeCubit.state, isA<HomeLoaded>());
      expect(repo.watchHomeCalls, 2);
    });

    test(
      'switches user cleanly when auth stream emits a new user summary',
      () async {
        homeCubit.loadHomeData();
        repo.homeController.add(_sampleSummary(userName: 'User One'));
        await pumpEventQueue();
        expect((homeCubit.state as HomeLoaded).summary.userName, 'User One');

        repo.homeController.add(
          _sampleSummary(userName: 'User Two', apps: const []),
        );
        await pumpEventQueue();
        final loaded = homeCubit.state as HomeLoaded;
        expect(loaded.summary.userName, 'User Two');
        expect(loaded.summary.applicationStats.total, 0);
      },
    );

    test('ApplicationDetailCubit verifies workspace membership before granting access', () async {
      final accepted = _sampleApp(
        status: 'accepted',
        reviewedAt: DateTime(2026, 12, 10, 9),
      );
      detailCubit.watchApplication('app_1', initialItem: accepted);

      repo.nextResolution = ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.granted,
        project: _sampleProject(),
        isLeader: false,
      );

      final resolution = await detailCubit.openWorkspace();
      expect(resolution?.status, WorkspaceAccessStatus.granted);
      expect(resolution?.isLeader, isFalse);
      expect(resolution?.project?.id, 'proj_1');
    });
  });

  group('HomeView & ApplicationDetailsScreen widget tests', () {
    setUp(() {
      getIt.registerSingleton<WatchUnreadNotificationCountUseCase>(
        _FakeUnreadCount(),
      );
    });
    tearDown(() {
      getIt.unregister<WatchUnreadNotificationCountUseCase>();
    });
    late _FakeHomeRepository repo;
    late HomeCubit homeCubit;
    late ApplicationDetailCubit detailCubit;

    setUp(() {
      repo = _FakeHomeRepository();
      homeCubit = HomeCubit(
        GetHomeDataUseCase(repo),
        PublishDraftUseCase(repo),
      );
      detailCubit = ApplicationDetailCubit(
        WatchApplicationDetailUseCase(repo),
        ResolveApplicationWorkspaceUseCase(repo),
      );
    });

    tearDown(() async {
      await homeCubit.close();
      await detailCubit.close();
    });

    testWidgets(
      'shows HomeSkeleton while loading and does not flash zero metrics',
      (tester) async {
        homeCubit.loadHomeData();

        await tester.pumpWidget(
          _wrapWithApp(
            home: BlocProvider.value(value: homeCubit, child: const HomeView()),
          ),
        );

        expect(find.byType(HomeSkeleton), findsOneWidget);
      },
    );

    testWidgets('renders empty Home state cleanly without fake numbers', (
      tester,
    ) async {
      homeCubit.loadHomeData();

      await tester.pumpWidget(
        _wrapWithApp(
          home: BlocProvider.value(value: homeCubit, child: const HomeView()),
        ),
      );

      repo.homeController.add(
        _sampleSummary(apps: const [], includeActiveProject: false),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maya Ali'), findsOneWidget);
      expect(find.text('You are all caught up.'), findsOneWidget);
      expect(find.text('No new recommendations right now'), findsOneWidget);
      expect(find.text('Your journey starts here.'), findsOneWidget);
      expect(find.text('Explore Projects'), findsWidgets);
      expect(find.text('No active workspaces yet'), findsOneWidget);
      expect(find.text('Recommended for you'), findsNothing);
    });

    testWidgets(
      'displays featured projects carousel and handles View Project action',
      (tester) async {
        homeCubit.loadHomeData();
        HomeProjectEntity? openedFeatured;

        await tester.pumpWidget(
          _wrapWithApp(
            home: BlocProvider.value(
              value: homeCubit,
              child: HomeView(onOpenFeaturedProject: (p) => openedFeatured = p),
            ),
          ),
        );

        repo.homeController.add(
          _sampleSummary(
            publishedProjects: const [
              HomeProjectEntity(
                id: 'feat_1',
                ownerId: 'leader_9',
                projectName: 'AI Study Planner',
                problemStatement: 'Personalized study schedules.',
                domainId: 'edtech',
                techStack: ['Flutter', 'Firebase'],
                totalOpenSeats: 3,
                activeMembers: 2,
                hoursPerWeek: '8h/w',
                duration: '6 weeks',
                status: 'published',
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Featured Opportunities'), findsOneWidget);
        expect(find.text('AI Study Planner'), findsOneWidget);
        expect(find.text('3 seats open'), findsOneWidget);

        await tester.ensureVisible(find.text('View Project'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View Project'));
        await tester.pump();
        expect(openedFeatured?.id, 'feat_1');
      },
    );

    testWidgets('shows error state and retries on tap', (tester) async {
      homeCubit.loadHomeData();

      await tester.pumpWidget(
        _wrapWithApp(
          home: BlocProvider.value(value: homeCubit, child: const HomeView()),
        ),
      );

      repo.homeController.addError(Exception('Boom'));
      await tester.pumpAndSettle();

      expect(find.text('Could Not Load Home'), findsOneWidget);
      repo.resetHomeStream();

      await tester.tap(find.text('Try Again'));
      await tester.pump();
      repo.homeController.add(_sampleSummary());
      await tester.pumpAndSettle();

      expect(find.text('My Applications'), findsOneWidget);
      expect(find.text('Smart Campus'), findsWidgets);
    });

    testWidgets(
      'navigates from Home application card to ApplicationDetailsScreen',
      (tester) async {
        homeCubit.loadHomeData();

        await tester.pumpWidget(
          _wrapWithApp(
            onGenerateRoute: (settings) {
              if (settings.name == RouteNames.applicationDetails) {
                final args = settings.arguments as ApplicationDetailsArguments;
                return MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: detailCubit,
                    child: ApplicationDetailsScreen(
                      applicationId: args.applicationId,
                      initialApplication: args.initialApplication,
                    ),
                  ),
                );
              }
              return null;
            },
            home: BlocProvider.value(value: homeCubit, child: const HomeView()),
          ),
        );

        repo.homeController.add(_sampleSummary());
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(HomeApplicationCard).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(HomeApplicationCard).first);
        await tester.pumpAndSettle();

        expect(find.text('Application Details'), findsOneWidget);
        expect(
          find.text('I built two Flutter apps with BLoC.'),
          findsOneWidget,
        );
        expect(find.text('https://github.com/maya'), findsOneWidget);
        expect(find.text('10h/week · Sat, Sun'), findsOneWidget);
        expect(find.text('Application Timeline'), findsOneWidget);
      },
    );

    testWidgets(
      'accepted application opens developer workspace when membership is valid',
      (tester) async {
        final accepted = _sampleApp(
          status: 'accepted',
          reviewedAt: DateTime(2026, 12, 10, 10),
        );
        repo.nextResolution = ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.granted,
          project: _sampleProject(),
          isLeader: false,
        );

        String? navigatedRoute;
        ProjectWorkspaceModel? navigatedProject;

        await tester.pumpWidget(
          _wrapWithApp(
            onGenerateRoute: (settings) {
              navigatedRoute = settings.name;
              if (settings.arguments is ProjectWorkspaceModel) {
                navigatedProject = settings.arguments as ProjectWorkspaceModel;
              }
              return MaterialPageRoute(
                builder: (_) => const Scaffold(body: Text('Workspace Opened')),
              );
            },
            home: BlocProvider.value(
              value: detailCubit,
              child: ApplicationDetailsScreen(
                applicationId: 'app_1',
                initialApplication: accepted,
              ),
            ),
          ),
        );

        repo.appController.add(accepted);
        await tester.pumpAndSettle();

        expect(find.text('Open Project Workspace'), findsOneWidget);
        expect(
          find.text('No written feedback was included with this decision.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Open Project Workspace'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open Project Workspace'));
        await tester.pumpAndSettle();

        expect(navigatedRoute, RouteNames.developerWorkspace);
        expect(navigatedProject?.id, 'proj_1');
        expect(find.text('Workspace Opened'), findsOneWidget);
      },
    );

    testWidgets(
      'accepted application shows honest message when membership is missing',
      (tester) async {
        final accepted = _sampleApp(
          status: 'accepted',
          reviewedAt: DateTime(2026, 12, 10, 10),
        );
        repo.nextResolution = const ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.membershipMissing,
          message: 'Membership record is not active yet.',
        );

        await tester.pumpWidget(
          _wrapWithApp(
            home: BlocProvider.value(
              value: detailCubit,
              child: ApplicationDetailsScreen(
                applicationId: 'app_1',
                initialApplication: accepted,
              ),
            ),
          ),
        );

        repo.appController.add(accepted);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Open Project Workspace'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open Project Workspace'));
        await tester.pumpAndSettle();

        expect(find.text('Membership record is not active yet.'), findsWidgets);
      },
    );

    testWidgets('renders HomeView cleanly in RTL without overflow', (
      tester,
    ) async {
      homeCubit.loadHomeData();

      await tester.pumpWidget(
        _wrapWithApp(
          textDirection: TextDirection.rtl,
          home: BlocProvider.value(value: homeCubit, child: const HomeView()),
        ),
      );

      repo.homeController.add(_sampleSummary());
      await tester.pumpAndSettle();

      expect(find.text('Maya Ali'), findsOneWidget);
      expect(find.text('My Applications'), findsOneWidget);
      expect(find.text('Continue Your Journey'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
