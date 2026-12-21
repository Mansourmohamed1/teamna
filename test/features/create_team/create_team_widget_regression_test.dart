import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_roles_view.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_stack_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/role_counter_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/team_builder_studio_widgets.dart';

class _FakeRepo implements CreateTeamRepositoryInterface {
  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    return const TeamOptionsDataEntity(
      domains: ['EdTech', 'FinTech'],
      techCategories: {},
      availableRoles: [],
      techCatalog: MasterTrackCatalog.catalog,
    );
  }

  @override
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) async => project;
}

Widget _wrapWithApp(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool isDark = false,
  double textScale = 1.0,
}) {
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MaterialApp(
      theme: isDark ? AppTheme.dark : AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(textDirection: direction, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'RoleCounterCard renders without overflow on 320px narrow screen & long title',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const role = TeamRoleEntity(
        title: 'Senior Cross-Platform Flutter & Firebase Architect',
        subtitle: 'Mobile · Flutter',
        category: 'mobile',
        count: 2,
        sourceSpecializationIds: ['flutter'],
        skills: [
          ProjectSkillRequirement(name: 'Dart & Flutter'),
          ProjectSkillRequirement(name: 'BLoC State Management'),
          ProjectSkillRequirement(name: 'REST API Integration'),
        ],
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: RoleCounterCard(
                role: role,
                onIncrement: () {},
                onDecrement: () {},
                onEdit: () {},
                onRemove: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Senior Cross-Platform Flutter & Firebase Architect'),
        findsOneWidget,
      );
      expect(find.text('Suggested'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BuildTeamStackView renders 18 tracks & Skill Blueprint in RTL without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeRepo();
      final cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
        saveProjectUseCase: SaveProjectUseCase(repo),
      );
      await cubit.loadInitialOptions();
      for (final track in cubit.formData.techCatalog.tracks.take(4)) {
        for (final spec in track.specializations.take(2)) {
          cubit.toggleSpecialization(spec);
        }
      }

      await tester.pumpWidget(
        _wrapWithApp(
          BlocProvider.value(value: cubit, child: const BuildTeamStackView()),
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Skill Blueprint'), findsOneWidget);
      expect(find.text('Categories (8)'), findsOneWidget);
      expect(find.text('All Tracks (18)'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
    },
  );

  testWidgets(
    'BuildTeamRolesView shows empty state & restores dismissed suggestions',
    (tester) async {
      tester.view.physicalSize = const Size(393, 851);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeRepo();
      final cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
        saveProjectUseCase: SaveProjectUseCase(repo),
      );
      await cubit.loadInitialOptions();

      await tester.pumpWidget(
        _wrapWithApp(
          BlocProvider.value(value: cubit, child: const BuildTeamRolesView()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No roles generated yet'), findsOneWidget);
      expect(find.text('Add Role'), findsNothing);
      expect(tester.takeException(), isNull);

      // Select Flutter, then remove and restore
      final flutterSpec =
          cubit.formData.techCatalog.tracks.first.specializations.first;
      cubit.toggleSpecialization(flutterSpec);
      await tester.pumpAndSettle();
      expect(find.text('Flutter Developer'), findsOneWidget);

      cubit.removeRole(0);
      await tester.pumpAndSettle();
      expect(find.text('Available Suggestions'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
    },
  );

  testWidgets(
    'CategoryTracksScreen displays Software & Engineering tracks without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(393, 851);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeRepo();
      final cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
        saveProjectUseCase: SaveProjectUseCase(repo),
      );
      await cubit.loadInitialOptions();

      await tester.pumpWidget(
        _wrapWithApp(
          BlocProvider.value(
            value: cubit,
            child: CategoryTracksScreen(
              category: MasterTrackCatalog.categories.first,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mobile Development'), findsOneWidget);
      expect(find.text('Frontend Development'), findsOneWidget);
      expect(find.text('Backend Development'), findsOneWidget);
      expect(find.text('Full Stack Development'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
    },
  );

  testWidgets(
    'BuildTeamStackView renders 8 category cards in Dark theme + RTL + 320px + 1.35x text scale without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeRepo();
      final cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
        saveProjectUseCase: SaveProjectUseCase(repo),
      );
      await cubit.loadInitialOptions();

      await tester.pumpWidget(
        _wrapWithApp(
          BlocProvider.value(value: cubit, child: const BuildTeamStackView()),
          direction: TextDirection.rtl,
          isDark: true,
          textScale: 1.35,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Software & Engineering'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
    },
  );

  testWidgets(
    'Full Stack card selection works without overflow and Done returns directly to Step 2',
    (tester) async {
      tester.view.physicalSize = const Size(393, 851);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeRepo();
      final cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
        saveProjectUseCase: SaveProjectUseCase(repo),
      );
      await cubit.loadInitialOptions();

      await tester.pumpWidget(
        _wrapWithApp(
          BlocProvider.value(value: cubit, child: const BuildTeamStackView()),
        ),
      );
      await tester.pumpAndSettle();

      // Step 2 -> CategoryTracksScreen(Software & Engineering)
      await tester.tap(find.text('Software & Engineering'));
      await tester.pumpAndSettle();
      expect(find.text('Full Stack Development'), findsOneWidget);

      // CategoryTracksScreen -> SoftwareTrackDetailScreen(fullstack)
      await tester.tap(find.text('Full Stack Development'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Select Full Stack card
      await tester.tap(find.text('Full Stack Development').last);
      await tester.pumpAndSettle();
      expect(
        cubit.formData.selectedSpecializationIds,
        contains('fullstack_web'),
      );
      expect(
        cubit.formData.roles.any((r) => r.title == 'Full Stack Developer'),
        isTrue,
      );

      // Tap Done -> returns directly to Step 2 (BuildTeamStackView)
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Your Skill Blueprint'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
    },
  );
}
