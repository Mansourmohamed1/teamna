import 'dart:io';

import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/create_team/data/datasources/create_team_remote_datasource.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/create_team/domain/repositories/create_team_repository.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_cover_upload_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class _FakeCreateTeamRepository implements CreateTeamRepositoryInterface {
  ProjectEntity? lastSavedProject;
  String? lastLocalCoverImagePath;
  bool? lastRemoveCoverImage;
  bool shouldThrowOnSave = false;
  String uploadedUrlToReturn = 'https://example.com/uploaded-cover.png';

  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    return const TeamOptionsDataEntity(
      domains: ['EdTech', 'Health', 'Transport', 'FinTech'],
      techCategories: {
        'Mobile': ['Flutter'],
      },
      availableRoles: [
        TeamRoleEntity(
          title: 'Flutter Developer',
          subtitle: 'Flutter · BLoC',
          category: 'mobile',
        ),
      ],
    );
  }

  @override
  Future<ProjectEntity> saveProject(
    ProjectEntity project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) async {
    lastSavedProject = project;
    lastLocalCoverImagePath = localCoverImagePath;
    lastRemoveCoverImage = removeCoverImage;

    if (localCoverImagePath != null && localCoverImagePath.isNotEmpty) {
      onUploadProgress?.call(0.5);
    }

    if (shouldThrowOnSave) {
      throw Exception('Storage upload failed');
    }

    final resolvedCover = removeCoverImage
        ? null
        : (localCoverImagePath != null && localCoverImagePath.isNotEmpty
              ? uploadedUrlToReturn
              : project.coverImageUrl);

    return ProjectEntity(
      id: project.id ?? 'proj_created',
      ownerId: 'leader_1',
      projectName: project.projectName,
      problemStatement: project.problemStatement,
      domain: project.domain,
      techStack: project.techStack,
      roles: project.roles,
      hoursPerWeek: project.hoursPerWeek,
      duration: project.duration,
      terms: project.terms,
      requireExitHandoff: project.requireExitHandoff,
      status: project.status,
      projectUrl: 't2mna.app/p/test',
      coverImageUrl: resolvedCover,
    );
  }
}

void main() {
  group('CreateTeamCubit cover image lifecycle', () {
    late _FakeCreateTeamRepository repo;
    late CreateTeamCubit cubit;

    setUp(() async {
      repo = _FakeCreateTeamRepository();
      cubit = CreateTeamCubit(
        getTeamOptionsUseCase: GetTeamOptionsUseCase(repo),
        saveProjectUseCase: SaveProjectUseCase(repo),
      );
      await cubit.loadInitialOptions();
      cubit.updateProblemInfo(
        projectName: 'Campus Carpool',
        problemStatement: 'Reliable student rides.',
      );
    });

    tearDown(() async {
      await cubit.close();
    });

    test(
      'creates project without cover image and keeps coverImageUrl null',
      () async {
        await cubit.submitProject(isDraft: false);

        expect(cubit.state, isA<CreateTeamSuccess>());
        final success = cubit.state as CreateTeamSuccess;
        expect(success.project.coverImageUrl, isNull);
        expect(repo.lastLocalCoverImagePath, isNull);
        expect(repo.lastRemoveCoverImage, isFalse);
      },
    );

    test(
      'creates project with local cover image and emits upload progress',
      () async {
        final emittedStates = <CreateTeamState>[];
        final sub = cubit.stream.listen(emittedStates.add);

        cubit.setLocalCoverImage('/tmp/cover.png');
        await cubit.submitProject(isDraft: false);
        await pumpEventQueue();
        await sub.cancel();

        expect(repo.lastLocalCoverImagePath, '/tmp/cover.png');
        expect(repo.lastRemoveCoverImage, isFalse);
        expect(
          emittedStates.any(
            (s) => s is CreateTeamLoading && s.uploadProgress == 0.5,
          ),
          isTrue,
        );
        final success = cubit.state as CreateTeamSuccess;
        expect(
          success.project.coverImageUrl,
          'https://example.com/uploaded-cover.png',
        );
        expect(cubit.formData.localCoverImagePath, isNull);
      },
    );

    test('handles upload failure cleanly without losing form data', () async {
      repo.shouldThrowOnSave = true;
      cubit.setLocalCoverImage('/tmp/cover.png');

      await cubit.submitProject(isDraft: false);

      expect(cubit.state, isA<CreateTeamError>());
      expect(
        (cubit.state as CreateTeamError).message,
        contains('Storage upload failed'),
      );
      expect(cubit.formData.projectName, 'Campus Carpool');
      expect(cubit.formData.localCoverImagePath, '/tmp/cover.png');
    });

    test(
      'preserves existing remote cover image when editing without changes',
      () async {
        cubit.loadDraft(
          const ProjectEntity(
            id: 'draft_1',
            ownerId: 'leader_1',
            projectName: 'Saved Draft',
            problemStatement: 'Details',
            domain: 'Health',
            techStack: ['Flutter'],
            roles: [],
            hoursPerWeek: '5–10h',
            duration: '8 weeks',
            terms: 'Learning project',
            requireExitHandoff: true,
            status: 'draft',
            coverImageUrl: 'https://example.com/existing.png',
          ),
        );

        await cubit.submitProject(isDraft: false);

        expect(repo.lastLocalCoverImagePath, isNull);
        expect(repo.lastRemoveCoverImage, isFalse);
        expect(
          repo.lastSavedProject?.coverImageUrl,
          'https://example.com/existing.png',
        );
        expect(
          (cubit.state as CreateTeamSuccess).project.coverImageUrl,
          'https://example.com/existing.png',
        );
      },
    );

    test(
      'replaces existing cover image when user picks a new local image',
      () async {
        cubit.loadDraft(
          const ProjectEntity(
            id: 'draft_1',
            ownerId: 'leader_1',
            projectName: 'Saved Draft',
            problemStatement: 'Details',
            domain: 'Health',
            techStack: ['Flutter'],
            roles: [],
            hoursPerWeek: '5–10h',
            duration: '8 weeks',
            terms: 'Learning project',
            requireExitHandoff: true,
            status: 'draft',
            coverImageUrl: 'https://example.com/existing.png',
          ),
        );

        repo.uploadedUrlToReturn = 'https://example.com/replaced.png';
        cubit.setLocalCoverImage('/tmp/new_cover.jpg');
        await cubit.submitProject(isDraft: false);

        expect(repo.lastLocalCoverImagePath, '/tmp/new_cover.jpg');
        expect(repo.lastRemoveCoverImage, isFalse);
        expect(
          (cubit.state as CreateTeamSuccess).project.coverImageUrl,
          'https://example.com/replaced.png',
        );
      },
    );

    test(
      'removes existing cover image and clears remote URL on save',
      () async {
        cubit.loadDraft(
          const ProjectEntity(
            id: 'draft_1',
            ownerId: 'leader_1',
            projectName: 'Saved Draft',
            problemStatement: 'Details',
            domain: 'Health',
            techStack: ['Flutter'],
            roles: [],
            hoursPerWeek: '5–10h',
            duration: '8 weeks',
            terms: 'Learning project',
            requireExitHandoff: true,
            status: 'draft',
            coverImageUrl: 'https://example.com/existing.png',
          ),
        );

        cubit.removeCoverImageSelection();
        await cubit.submitProject(isDraft: false);

        expect(repo.lastRemoveCoverImage, isTrue);
        expect(repo.lastSavedProject?.coverImageUrl, isNull);
        expect(
          (cubit.state as CreateTeamSuccess).project.coverImageUrl,
          isNull,
        );
      },
    );
  });

  group('Cover image file validation & ProjectCoverUploadCard', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('t2mna_cover_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('validates extension, missing file, and max size', () {
      final missing = File('${tempDir.path}/missing.png');
      expect(
        CreateTeamRemoteDataSourceImpl.validateCoverImageFile(missing),
        contains('could not be found'),
      );

      final unsupported = File('${tempDir.path}/doc.pdf')
        ..writeAsBytesSync([1, 2, 3]);
      expect(
        CreateTeamRemoteDataSourceImpl.validateCoverImageFile(unsupported),
        contains('Unsupported image format'),
      );

      final valid = File('${tempDir.path}/valid.png')
        ..writeAsBytesSync([137, 80, 78, 71]);
      expect(
        CreateTeamRemoteDataSourceImpl.validateCoverImageFile(valid),
        isNull,
      );

      final validJpg = File('${tempDir.path}/valid.jpg')
        ..writeAsBytesSync([255, 216, 255]);
      expect(
        CreateTeamRemoteDataSourceImpl.validateCoverImageFile(validJpg),
        isNull,
      );

      final validWebp = File('${tempDir.path}/valid.webp')
        ..writeAsBytesSync([82, 73, 70, 70]);
      expect(
        CreateTeamRemoteDataSourceImpl.validateCoverImageFile(validWebp),
        isNull,
      );

      final oversized = File('${tempDir.path}/too_big.png')
        ..writeAsBytesSync(
          List<int>.filled(
            CreateTeamRemoteDataSourceImpl.maxCoverImageBytes + 1,
            1,
          ),
        );
      expect(
        CreateTeamRemoteDataSourceImpl.validateCoverImageFile(oversized),
        contains('5 MB or smaller'),
      );
    });

    testWidgets('renders default domain fallback and supports pick + remove', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final validFile = File('${tempDir.path}/cover.png')
        ..writeAsBytesSync([137, 80, 78, 71, 13, 10, 26, 10]);

      String? selectedPath;
      var removed = false;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return ProjectCoverUploadCard(
                      domain: 'fintech',
                      projectName: 'PayMate',
                      remoteImageUrl: removed
                          ? null
                          : 'https://example.com/a.png',
                      localImagePath: selectedPath,
                      removeCoverImage: removed,
                      imagePickerOverride: () async => validFile.path,
                      onImageSelected: (path) => setState(() {
                        selectedPath = path;
                        removed = false;
                      }),
                      onRemoveImage: () => setState(() {
                        selectedPath = null;
                        removed = true;
                      }),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Optional'), findsOneWidget);
      expect(find.text('Uploaded cover'), findsOneWidget);
      expect(find.text('Change cover'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      await tester.ensureVisible(find.text('Remove'));
      await tester.tap(find.text('Remove'));
      await tester.pump();

      expect(find.text('Default · FinTech'), findsOneWidget);
      expect(find.text('Upload cover'), findsOneWidget);
      expect(find.text('Remove'), findsNothing);

      await tester.ensureVisible(find.text('Upload cover'));
      await tester.tap(find.text('Upload cover'));
      await tester.pump();

      expect(selectedPath, validFile.path);
      expect(find.text('Custom cover selected'), findsOneWidget);
    });

    testWidgets(
      'TeamnaHomeBackground covers full screen across mobile & tablet without blocking taps',
      (tester) async {
        for (final size in const [
          Size(320, 568),
          Size(375, 812),
          Size(768, 1024),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          var tapped = false;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TeamnaHomeBackground(
                  child: Center(
                    child: ElevatedButton(
                      onPressed: () => tapped = true,
                      child: const Text('Tap Me'),
                    ),
                  ),
                ),
              ),
            ),
          );

          final bgFinder = find.byType(TeamnaHomeBackground);
          expect(tester.getSize(bgFinder), size);
          await tester.tap(find.text('Tap Me'));
          expect(tapped, isTrue);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
