import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';
import 'package:t2mna/features/Explore/data/datasources/project_attachments_datasource.dart';
import 'package:t2mna/features/Explore/domain/repositories/project_attachments_repository.dart';
import 'package:t2mna/features/Explore/presentation/cubit/project_attachments_cubit.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/Explore/domain/repositories/explore_repository.dart';
import 'package:t2mna/features/Explore/domain/usecases/get_explore_projects_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/resolve_explore_workspace_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/submit_application_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/watch_project_details_usecase.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_state.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_details_screen.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_screen.dart';
import 'package:t2mna/features/Explore/presentation/widgets/explore_header_and_filters.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class _EmptyAttachmentsRepository implements ProjectAttachmentsRepository {
  @override
  Stream<List<ProjectAttachmentModel>> watchAttachments(String projectId) =>
      Stream.value(const []);

  @override
  Future<void> deleteAttachment({
    required String projectId,
    required ProjectAttachmentModel attachment,
  }) => throw UnimplementedError();

  @override
  Future<AttachmentUploadResult> uploadAttachments({
    required String projectId,
    required List<PendingAttachmentFile> files,
    void Function(double progress)? onProgress,
  }) => throw UnimplementedError();
}

class _FakeExploreRepository implements ExploreRepositoryInterface {
  StreamController<List<ExploreProjectEntity>> listCtrl =
      StreamController<List<ExploreProjectEntity>>.broadcast();
  final Map<String, StreamController<ExploreProjectEntity?>> detailCtrls = {};

  ApplicationEntity? lastSubmittedApplication;
  Object? submitError;
  Completer<void>? submitCompleter;
  int submitCalls = 0;
  ApplicationWorkspaceResolution workspaceResolution =
      const ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.membershipMissing,
        message: 'Membership missing.',
      );

  int listWatchCalls = 0;

  @override
  Future<List<ExploreProjectEntity>> fetchMoreProjects({
    required String lastProjectId,
    int limit = 20,
  }) async => const [];

  void resetListStream() {
    listCtrl.close();
    listCtrl = StreamController<List<ExploreProjectEntity>>.broadcast();
  }

  StreamController<ExploreProjectEntity?> controllerFor(String projectId) {
    return detailCtrls.putIfAbsent(
      projectId,
      () => StreamController<ExploreProjectEntity?>.broadcast(),
    );
  }

  @override
  Stream<List<ExploreProjectEntity>> watchExploreProjects() {
    listWatchCalls++;
    return listCtrl.stream;
  }

  @override
  Stream<ExploreProjectEntity?> watchProjectDetails(String projectId) {
    return controllerFor(projectId).stream;
  }

  @override
  Future<void> submitApplication(ApplicationEntity application) async {
    submitCalls++;
    await submitCompleter?.future;
    if (submitError != null) {
      throw submitError!;
    }
    lastSubmittedApplication = application;
  }

  @override
  Future<ApplicationWorkspaceResolution> resolveProjectWorkspace(
    String projectId,
  ) async {
    return workspaceResolution;
  }

  Future<void> dispose() async {
    await listCtrl.close();
    for (final ctrl in detailCtrls.values) {
      await ctrl.close();
    }
  }
}

ExploreProjectEntity _makeProject({
  required String id,
  String ownerId = 'leader_1',
  String title = 'Smart Campus',
  String description = 'Helping students share rides and collaborate.',
  String category = 'Transport',
  List<String> stack = const ['Flutter', 'Firebase'],
  List<ExploreRoleEntity> openRoles = const [
    ExploreRoleEntity(
      title: 'Flutter Developer',
      commitment: '8h/w',
      totalSeats: 2,
      filledSeats: 0,
    ),
  ],
  int matchScore = 0,
  String match = '',
  DateTime? createdAt,
  int members = 2,
  int totalMembers = 4,
  String status = 'published',
  bool acceptingApplications = true,
  bool hasExplicitSeatLimit = true,
  int? openSeatsCount = 2,
  bool isCurrentUserMember = false,
  String? userApplicationId,
  String? userApplicationStatus,
  List<ExploreTeamMemberEntity> teamMembers = const [],
}) {
  return ExploreProjectEntity(
    id: id,
    ownerId: ownerId,
    title: title,
    description: description,
    category: category,
    age: '2h ago',
    match: match,
    matchScore: matchScore,
    roles: openRoles.map((r) => r.title).toList(),
    stack: stack,
    openRoles: openRoles,
    leader: 'Sara Mostafa',
    verified: true,
    members: members,
    totalMembers: totalMembers,
    commitment: '8h/w · 8w',
    stage: 'Building',
    status: status,
    createdAt: createdAt ?? DateTime(2026, 12, 10),
    weeklyHours: 8,
    durationWeeks: 8,
    terms: 'Learning project',
    acceptingApplications: acceptingApplications,
    hasExplicitSeatLimit: hasExplicitSeatLimit,
    openSeatsCount: openSeatsCount,
    isCurrentUserMember: isCurrentUserMember,
    userApplicationId: userApplicationId,
    userApplicationStatus: userApplicationStatus,
    teamMembers: teamMembers,
  );
}

ProjectWorkspaceModel _workspace({
  required String id,
  required String ownerId,
}) {
  return ProjectWorkspaceModel(
    id: id,
    projectName: 'Smart Campus',
    projectUrl: 't2mna.app/p/$id',
    problemStatement: 'Desc',
    domainId: 'transport',
    status: 'published',
    createdByUserId: ownerId,
    createdAt: DateTime(2026, 12, 1),
    techStack: const ['Flutter'],
    totalOpenSeats: 1,
    commitment: const ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: 8,
      requireExitHandoff: true,
      term: 'learning',
      weeklyHours: 8,
    ),
    members: {
      ownerId: const ProjectMemberModel(
        userId: 'leader_1',
        role: 'leader',
        leadershipRole: 'leader',
      ),
      'user_1': const ProjectMemberModel(
        userId: 'user_1',
        role: 'Flutter Developer',
        leadershipRole: 'member',
      ),
    },
    requiredRoles: const {},
  );
}

Widget _wrapApp({
  required Widget home,
  Key? appKey,
  Size size = const Size(375, 812),
  TextDirection textDirection = TextDirection.ltr,
  RouteFactory? onGenerateRoute,
}) {
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MediaQuery(
      data: MediaQueryData(size: size, disableAnimations: true),
      child: Directionality(
        textDirection: textDirection,
        child: ToastificationWrapper(
          child: MaterialApp(
            key: appKey,
            onGenerateRoute: onGenerateRoute,
            home: home,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Explore recruitment lifecycle eligibility', () {
    test('published and active projects can accept applications', () {
      expect(_makeProject(id: 'published').isOpenForApplications, isTrue);
      expect(
        _makeProject(id: 'active', status: 'active').isOpenForApplications,
        isTrue,
      );
      expect(
        _makeProject(
          id: 'active-uppercase',
          status: ' ACTIVE ',
        ).isOpenForApplications,
        isTrue,
      );
    });

    test('completed and archived projects cannot accept applications', () {
      expect(
        _makeProject(
          id: 'completed',
          status: 'completed',
        ).isOpenForApplications,
        isFalse,
      );
      expect(
        _makeProject(id: 'archived', status: 'archived').isOpenForApplications,
        isFalse,
      );
    });
  });

  group('ExploreCubit logic: listing, search, domain filter, sorting, featured', () {
    late _FakeExploreRepository repo;
    late ExploreCubit cubit;

    setUp(() {
      repo = _FakeExploreRepository();
      cubit = ExploreCubit(
        getExploreProjectsUseCase: GetExploreProjectsUseCase(repo),
        submitApplicationUseCase: SubmitApplicationUseCase(repo),
        watchProjectDetailsUseCase: WatchProjectDetailsUseCase(repo),
        resolveExploreWorkspaceUseCase: ResolveExploreWorkspaceUseCase(repo),
        currentUserIdOverride: 'user_1',
      );
    });

    tearDown(() async {
      await cubit.close();
      await repo.dispose();
    });

    test('computes eligible featured projects and excludes owned/member/applied/closed', () async {
      cubit.startWatchingProjects();
      expect(cubit.state, isA<ExploreLoading>());

      repo.listCtrl.add([
        _makeProject(
          id: 'p_eligible',
          title: 'Eligible AI',
          category: 'EdTech',
          matchScore: 2,
          openSeatsCount: 3,
        ),
        _makeProject(
          id: 'p_owned',
          ownerId: 'user_1',
          title: 'My Owned Project',
          category: 'Health',
        ),
        _makeProject(
          id: 'p_member',
          title: 'Joined Team',
          category: 'FinTech',
          isCurrentUserMember: true,
        ),
        _makeProject(
          id: 'p_applied',
          title: 'Pending App Project',
          category: 'Social',
          userApplicationStatus: 'pending',
        ),
        _makeProject(
          id: 'p_closed',
          title: 'Full Project',
          category: 'Transport',
          openSeatsCount: 0,
          openRoles: const [
            ExploreRoleEntity(
              title: 'Dev',
              commitment: '8h/w',
              filled: true,
              totalSeats: 1,
              filledSeats: 1,
            ),
          ],
        ),
      ]);
      await pumpEventQueue();

      final loaded = cubit.state as ExploreLoaded;
      expect(loaded.allProjects.length, 5);
      expect(loaded.featuredProjects.map((p) => p.id), ['p_eligible']);
    });

    test(
      'ignores concurrent application submissions while the first is pending',
      () async {
        cubit.startWatchingProjects();
        repo.listCtrl.add([_makeProject(id: 'p1')]);
        await Future<void>.delayed(Duration.zero);

        repo.submitCompleter = Completer<void>();
        final first = cubit.submitApplication(
          project: _makeProject(id: 'p1'),
          roleId: 'role-flutter',
          roleTitle: 'Flutter Developer',
          pitch: 'I can help.',
          portfolioLinks: const [],
          weeklyHours: '10h',
          availableDays: const {'Sat'},
        );
        final second = cubit.submitApplication(
          project: _makeProject(id: 'p1'),
          roleId: 'role-flutter',
          roleTitle: 'Flutter Developer',
          pitch: 'I can help.',
          portfolioLinks: const [],
          weeklyHours: '10h',
          availableDays: const {'Sat'},
        );

        expect(repo.submitCalls, 1);
        repo.submitCompleter!.complete();
        await Future.wait([first, second]);
        expect(repo.submitCalls, 1);
        expect(repo.lastSubmittedApplication?.roleId, 'role-flutter');
      },
    );

    test(
      'filters by search query, domain chip, and sorts accurately',
      () async {
        cubit.startWatchingProjects();
        repo.listCtrl.add([
          _makeProject(
            id: 'p1',
            title: 'Alpha Rides',
            category: 'Transport',
            stack: ['Flutter', 'Maps'],
            createdAt: DateTime(2026, 12, 1),
            openSeatsCount: 1,
            matchScore: 1,
          ),
          _makeProject(
            id: 'p2',
            title: 'Beta Health',
            category: 'Health',
            stack: ['Node.js', 'PostgreSQL'],
            openRoles: const [
              ExploreRoleEntity(title: 'Back-End Engineer', commitment: '8h/w'),
            ],
            createdAt: DateTime(2026, 12, 10),
            openSeatsCount: 4,
            matchScore: 0,
          ),
          _makeProject(
            id: 'p3',
            title: 'Gamma Study',
            category: 'EdTech',
            stack: ['Flutter', 'Firebase'],
            createdAt: DateTime(2026, 12, 5),
            openSeatsCount: 2,
            matchScore: 2,
          ),
        ]);
        await pumpEventQueue();

        // Default sort: mostRelevant -> matchScore descending (p3, p1, p2)
        var loaded = cubit.state as ExploreLoaded;
        expect(loaded.visibleProjects.map((p) => p.id), ['p3', 'p1', 'p2']);

        // Latest sort -> p2, p3, p1
        cubit.selectSortOption(ExploreSortOption.latest);
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.visibleProjects.map((p) => p.id), ['p2', 'p3', 'p1']);

        // Most open seats -> p2 (4), p3 (2), p1 (1)
        cubit.selectSortOption(ExploreSortOption.mostOpenSeats);
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.visibleProjects.map((p) => p.id), ['p2', 'p3', 'p1']);

        // Search by tech stack
        cubit.updateSearch('flutter');
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.visibleProjects.map((p) => p.id).toSet(), {'p1', 'p3'});

        // Domain filter
        cubit.selectDomain('Transport');
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.visibleProjects.map((p) => p.id), ['p1']);

        // Reset filters
        cubit.resetAllFilters();
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.visibleProjects.length, 3);
        expect(loaded.selectedDomain, 'All');
      },
    );

    test(
      'loadProjectDetails clears stale project immediately when switching IDs',
      () async {
        cubit.startWatchingProjects();
        cubit.loadProjectDetails('p1');
        repo
            .controllerFor('p1')
            .add(_makeProject(id: 'p1', title: 'Project One'));
        await pumpEventQueue();

        var loaded = cubit.state as ExploreLoaded;
        expect(loaded.detailProject?.title, 'Project One');

        cubit.loadProjectDetails('p2');
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.detailProjectId, 'p2');
        expect(loaded.detailStatus, ExploreDetailStatus.loading);
        expect(loaded.detailProject, isNull);

        repo
            .controllerFor('p2')
            .add(_makeProject(id: 'p2', title: 'Project Two'));
        await pumpEventQueue();
        loaded = cubit.state as ExploreLoaded;
        expect(loaded.detailStatus, ExploreDetailStatus.loaded);
        expect(loaded.detailProject?.id, 'p2');
        expect(loaded.detailProject?.title, 'Project Two');
      },
    );
  });

  group('ExploreScreen widget tests', () {
    late _FakeExploreRepository repo;
    late ExploreCubit cubit;

    setUp(() {
      repo = _FakeExploreRepository();
      cubit = ExploreCubit(
        getExploreProjectsUseCase: GetExploreProjectsUseCase(repo),
        submitApplicationUseCase: SubmitApplicationUseCase(repo),
        watchProjectDetailsUseCase: WatchProjectDetailsUseCase(repo),
        resolveExploreWorkspaceUseCase: ResolveExploreWorkspaceUseCase(repo),
        currentUserIdOverride: 'user_1',
      );
    });

    tearDown(() async {
      await cubit.close();
      await repo.dispose();
    });

    testWidgets(
      'renders loading skeleton, error retry, empty reset, and real projects without promo banner',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        cubit.startWatchingProjects();

        await tester.pumpWidget(_wrapApp(home: ProjectScreen(cubit: cubit)));
        expect(find.byType(ProjectLoadingSkeleton), findsOneWidget);

        // Error state and retry
        repo.listCtrl.addError(Exception('Offline'));
        await tester.pumpAndSettle();
        expect(find.byType(ProjectErrorState), findsOneWidget);

        repo.resetListStream();
        await tester.ensureVisible(find.text('Try Again'));
        await tester.tap(find.text('Try Again'));
        await tester.pump();
        expect(repo.listWatchCalls, 2);

        // Emit real projects
        repo.listCtrl.add([
          _makeProject(
            id: 'p1',
            title: 'Campus Carpool',
            category: 'Transport',
          ),
        ]);
        await tester.pumpAndSettle();

        expect(find.text('Explore Projects'), findsOneWidget);
        expect(find.text('Featured Projects'), findsOneWidget);
        expect(find.text('All Projects'), findsOneWidget);
        expect(find.text('Campus Carpool'), findsWidgets);

        // Filter to empty domain -> empty state + reset
        await tester.scrollUntilVisible(
          find.text('FinTech'),
          180,
          scrollable: find.descendant(
            of: find.byType(ExploreDomainFilters),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.tap(find.text('FinTech'));
        await tester.pumpAndSettle();
        expect(find.byType(ProjectEmptyState), findsOneWidget);

        await tester.ensureVisible(find.text('Reset filters'));
        await tester.tap(find.text('Reset filters'));
        await tester.pumpAndSettle();
        expect(find.text('Campus Carpool'), findsWidgets);
      },
    );

    testWidgets(
      'renders cleanly across narrow, tablet 2-col, and RTL Arabic layouts',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        cubit.startWatchingProjects();
        repo.listCtrl.add([
          _makeProject(id: 'p1', title: 'Project Alpha', category: 'EdTech'),
          _makeProject(id: 'p2', title: 'Project Beta', category: 'Health'),
          _makeProject(id: 'p3', title: 'Project Gamma', category: 'FinTech'),
        ]);

        for (final config in [
          (size: const Size(340, 740), dir: TextDirection.ltr),
          (size: const Size(768, 1024), dir: TextDirection.ltr),
          (size: const Size(375, 812), dir: TextDirection.rtl),
        ]) {
          tester.view.physicalSize = config.size;
          await tester.pumpWidget(
            _wrapApp(
              appKey: ValueKey('${config.size}_${config.dir}'),
              size: config.size,
              textDirection: config.dir,
              home: ProjectScreen(cubit: cubit),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Project Alpha'), findsWidgets);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('ProjectDetailsScreen & Application CTA state tests', () {
    late _FakeExploreRepository repo;
    late ExploreCubit cubit;

    setUp(() {
      sl.registerFactory<ProjectAttachmentsCubit>(
        () => ProjectAttachmentsCubit(_EmptyAttachmentsRepository()),
      );
      repo = _FakeExploreRepository();
      cubit = ExploreCubit(
        getExploreProjectsUseCase: GetExploreProjectsUseCase(repo),
        submitApplicationUseCase: SubmitApplicationUseCase(repo),
        watchProjectDetailsUseCase: WatchProjectDetailsUseCase(repo),
        resolveExploreWorkspaceUseCase: ResolveExploreWorkspaceUseCase(repo),
        currentUserIdOverride: 'user_1',
      );
    });

    tearDown(() async {
      await sl.unregister<ProjectAttachmentsCubit>();
      await cubit.close();
      await repo.dispose();
    });

    testWidgets('shows Apply Now for eligible user and submits application', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapApp(
          home: BlocProvider.value(
            value: cubit,
            child: ProjectDetailsScreen(
              projectId: 'p1',
              cubit: cubit,
              currentUserIdOverride: 'user_1',
            ),
          ),
        ),
      );
      expect(find.byType(ProjectLoadingSkeleton), findsOneWidget);

      repo.controllerFor('p1').add(_makeProject(id: 'p1', title: 'Care Hub'));
      await tester.pumpAndSettle();

      expect(find.text('Care Hub'), findsOneWidget);
      expect(find.text('Apply Now'), findsOneWidget);

      await tester.tap(find.text('Apply Now'));
      await tester.pumpAndSettle();

      expect(find.text('Choose a role to apply for'), findsOneWidget);
      expect(find.text('Apply to join'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('apply-role-Flutter Developer')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Apply to join'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'I have 3 years of Flutter experience.',
      );
      await tester.ensureVisible(find.text('Send Application'));
      await tester.tap(find.text('Send Application'));
      await tester.pumpAndSettle();

      expect(repo.lastSubmittedApplication?.projectId, 'p1');
      expect(find.text('Application sent'), findsOneWidget);
    });

    testWidgets(
      'handles duplicate/error submission gracefully in ApplyProjectScreen',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        repo.submitError = Exception(
          'You already have an active application for this project.',
        );

        await tester.pumpWidget(
          _wrapApp(
            home: BlocProvider.value(
              value: cubit,
              child: ProjectDetailsScreen(
                projectId: 'p1',
                cubit: cubit,
                currentUserIdOverride: 'user_1',
              ),
            ),
          ),
        );

        repo.controllerFor('p1').add(_makeProject(id: 'p1'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Apply Now'));
        await tester.pumpAndSettle();

        expect(find.text('Choose a role to apply for'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('apply-role-Flutter Developer')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'My pitch');
        await tester.ensureVisible(find.text('Send Application'));
        await tester.tap(find.text('Send Application'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.text('You already have an active application for this project.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('canceling role selection does not open an application form', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapApp(
          home: BlocProvider.value(
            value: cubit,
            child: ProjectDetailsScreen(
              projectId: 'p_cancel',
              cubit: cubit,
              currentUserIdOverride: 'user_1',
            ),
          ),
        ),
      );
      repo.controllerFor('p_cancel').add(_makeProject(id: 'p_cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Now'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a role to apply for'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Apply to join'), findsNothing);
      expect(find.text('Apply Now'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'maps all remaining CTA conditions and verified workspace routing',
      (tester) async {
        tester.view.physicalSize = const Size(375, 812);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        String? pushedRoute;

        Widget buildFor(String id) => _wrapApp(
          appKey: ValueKey(id),
          onGenerateRoute: (settings) {
            pushedRoute = settings.name;
            if (settings.name == RouteNames.applicationDetails) {
              final args = settings.arguments as ApplicationDetailsArguments;
              return MaterialPageRoute(
                builder: (_) =>
                    Scaffold(body: Text('AppDetails:${args.applicationId}')),
              );
            }
            return MaterialPageRoute(
              builder: (_) => Scaffold(body: Text('Route:${settings.name}')),
            );
          },
          home: BlocProvider.value(
            value: cubit,
            child: ProjectDetailsScreen(
              projectId: id,
              cubit: cubit,
              currentUserIdOverride: 'user_1',
            ),
          ),
        );

        // 1. Owner -> Manage Project -> LeaderWorkspace
        repo.workspaceResolution = ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.granted,
          project: _workspace(id: 'p_own', ownerId: 'user_1'),
          isLeader: true,
        );
        await tester.pumpWidget(buildFor('p_own'));
        repo
            .controllerFor('p_own')
            .add(_makeProject(id: 'p_own', ownerId: 'user_1'));
        await tester.pumpAndSettle();
        expect(find.text('Manage Project'), findsOneWidget);
        await tester.tap(find.text('Manage Project'));
        await tester.pumpAndSettle();
        expect(pushedRoute, RouteNames.leaderWorkspace);

        // 2. Pending application -> Application Pending -> ApplicationDetails
        pushedRoute = null;
        await tester.pumpWidget(buildFor('p_pend'));
        repo
            .controllerFor('p_pend')
            .add(
              _makeProject(
                id: 'p_pend',
                userApplicationId: 'app_99',
                userApplicationStatus: 'pending',
              ),
            );
        await tester.pumpAndSettle();
        expect(find.text('Application Pending'), findsOneWidget);
        await tester.tap(find.text('Application Pending'));
        await tester.pumpAndSettle();
        expect(pushedRoute, RouteNames.applicationDetails);
        expect(find.text('AppDetails:app_99'), findsOneWidget);

        // 3. Accepted application -> Open Workspace -> DeveloperWorkspace
        pushedRoute = null;
        repo.workspaceResolution = ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.granted,
          project: _workspace(id: 'p_acc', ownerId: 'leader_1'),
          isLeader: false,
        );
        await tester.pumpWidget(buildFor('p_acc'));
        repo
            .controllerFor('p_acc')
            .add(
              _makeProject(
                id: 'p_acc',
                userApplicationId: 'app_100',
                userApplicationStatus: 'accepted',
              ),
            );
        await tester.pumpAndSettle();
        expect(find.text('Open Workspace'), findsOneWidget);
        await tester.tap(find.text('Open Workspace'));
        await tester.pumpAndSettle();
        expect(pushedRoute, RouteNames.developerWorkspace);

        // 4. Rejected application -> Application Reviewed
        await tester.pumpWidget(buildFor('p_rej'));
        repo
            .controllerFor('p_rej')
            .add(
              _makeProject(
                id: 'p_rej',
                userApplicationId: 'app_101',
                userApplicationStatus: 'rejected',
              ),
            );
        await tester.pumpAndSettle();
        expect(find.text('Application Reviewed'), findsOneWidget);

        // 5. Closed project -> Applications Closed
        await tester.pumpWidget(buildFor('p_closed'));
        repo
            .controllerFor('p_closed')
            .add(_makeProject(id: 'p_closed', acceptingApplications: false));
        await tester.pumpAndSettle();
        expect(find.text('Applications Closed'), findsOneWidget);

        // 6. Existing member -> Open Workspace & renders real teamMembers
        await tester.pumpWidget(buildFor('p_mem'));
        repo
            .controllerFor('p_mem')
            .add(
              _makeProject(
                id: 'p_mem',
                isCurrentUserMember: true,
                teamMembers: const [
                  ExploreTeamMemberEntity(
                    userId: 'leader_1',
                    displayName: 'Sara Mostafa',
                    initials: 'SM',
                    role: 'leader',
                    leadershipRole: 'leader',
                  ),
                  ExploreTeamMemberEntity(
                    userId: 'user_1',
                    displayName: 'Maya Ali',
                    initials: 'MA',
                    role: 'Flutter Developer',
                  ),
                ],
              ),
            );
        await tester.pumpAndSettle();
        expect(find.text('Open Workspace'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Maya Ali'),
          400,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Maya Ali'), findsOneWidget);
      },
    );

    testWidgets('shows unavailable state when project is deleted/missing', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapApp(
          home: BlocProvider.value(
            value: cubit,
            child: ProjectDetailsScreen(
              projectId: 'missing_proj',
              cubit: cubit,
              currentUserIdOverride: 'user_1',
            ),
          ),
        ),
      );
      repo.controllerFor('missing_proj').add(null);
      await tester.pumpAndSettle();
      expect(find.text('Project Unavailable'), findsOneWidget);
    });
  });
}
