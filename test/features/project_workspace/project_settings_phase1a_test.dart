import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_cover_upload_card.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_settings_screen.dart';

class _FakeWorkspaceManagementRepo implements WorkspaceManagementRepository {
  String? lastProjectId;
  Map<String, dynamic>? lastChanges;
  String? lastActorId;
  Exception? errorToThrow;

  @override
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastProjectId = projectId;
    lastChanges = changes;
    lastActorId = actorId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaUploadService implements MediaUploadService {
  _FakeMediaUploadService({this.shouldFail = false});

  final bool shouldFail;
  int uploadCalls = 0;

  @override
  Future<String> uploadFile({
    required File file,
    required UploadFileType fileType,
    String? folder,
    void Function(double progress)? onProgress,
  }) async {
    uploadCalls++;
    if (shouldFail) {
      throw Exception('Cloudinary upload failed');
    }
    onProgress?.call(0.5);
    onProgress?.call(1.0);
    return 'https://res.cloudinary.com/demo/image/upload/v1/updated_cover.png';
  }

  @override
  Future<void> deleteByUrl(String url) async {}
}

ProjectWorkspaceModel _sampleProject({String? coverImageUrl}) {
  return ProjectWorkspaceModel(
    id: 'proj_123',
    projectName: 'Teamna Workspace',
    projectUrl: 'https://t2mna.app/p/proj_123',
    problemStatement: 'Streamline team collaboration',
    domainId: 'edtech',
    status: 'published',
    coverImageUrl: coverImageUrl,
    createdByUserId: 'leader_1',
    techStack: ['Flutter', 'Firebase'],
    totalOpenSeats: 3,
    commitment: ProjectCommitmentModel(
      durationType: 'preset',
      durationWeeks: 8,
      requireExitHandoff: true,
      term: 'learning',
      weeklyHours: 10,
    ),
    members: {},
    requiredRoles: {},
  );
}

void main() {
  test(
    'ProjectWorkspaceModel.fromMap handles legacy & coverImage fields safely',
    () {
      final model = ProjectWorkspaceModel.fromMap({
        'id': 'p1',
        'projectName': 'Legacy App',
        'coverImage':
            'https://res.cloudinary.com/demo/image/upload/v1/cover.png',
      });
      expect(model.id, 'p1');
      expect(model.projectName, 'Legacy App');
      expect(
        model.coverImageUrl,
        'https://res.cloudinary.com/demo/image/upload/v1/cover.png',
      );
      expect(model.techStack, isEmpty);
      expect(model.commitment.weeklyHours, 0);
    },
  );

  test('WorkspaceManagementCubit.updateProject forwards partial changes & handles errors', () async {
    final repo = _FakeWorkspaceManagementRepo();
    final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));

    await cubit.updateProject('proj_123', {
      'projectName': 'Updated Name',
      'coverImage': 'https://example.com/c.png',
    }, actorId: 'leader_1');
    expect(repo.lastProjectId, 'proj_123');
    expect(repo.lastChanges?['coverImage'], 'https://example.com/c.png');
    expect(cubit.state.error, isNull);
    expect(cubit.state.successMessage, 'Project information saved.');

    repo.errorToThrow = Exception('Permission denied');
    await cubit.updateProject('proj_123', {'projectName': 'X'}, actorId: 'u2');
    expect(cubit.state.error, contains('Permission denied'));
    await cubit.close();
  });

  testWidgets(
    'ProjectSettingsScreen prefills data, uploads replacement cover, and updates same project',
    (tester) async {
      late Directory tempDir;
      late File tempFile;
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('t2mna_cover_test');
        tempFile = File('${tempDir.path}/new_cover.png');
        await tempFile.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);
      });
      addTearDown(() => tempDir.delete(recursive: true));

      final repo = _FakeWorkspaceManagementRepo();
      final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));
      final uploadService = _FakeMediaUploadService();

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: BlocProvider.value(
              value: cubit,
              child: ProjectSettingsScreen(
                project: _sampleProject(),
                isLeader: true,
                currentUserId: 'leader_1',
                mediaUploadService: uploadService,
                imagePickerOverride: () async => tempFile.path,
                onOpenHandoffs: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Teamna Workspace'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Project Appearance'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('Project Appearance'), findsOneWidget);

      final changeImgBtn = find.text('Change Image');
      await tester.ensureVisible(changeImgBtn);
      await tester.pump();
      await tester.tap(changeImgBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final coverBtn = find.descendant(
        of: find.byType(ProjectCoverUploadCard),
        matching: find.byType(OutlinedButton),
      );
      await tester.ensureVisible(coverBtn);
      await tester.pump();
      await tester.tap(coverBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final saveBtn = find.text('Save Cover');
      await tester.ensureVisible(saveBtn);
      await tester.pump();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(uploadService.uploadCalls, 1);
      expect(repo.lastProjectId, 'proj_123');
      expect(
        repo.lastChanges?['coverImage'],
        'https://res.cloudinary.com/demo/image/upload/v1/updated_cover.png',
      );
      await cubit.close();
    },
  );

  testWidgets(
    'ProjectSettingsScreen preserves form & skips updateProject when cover upload fails',
    (tester) async {
      late Directory tempDir;
      late File tempFile;
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('t2mna_cover_fail');
        tempFile = File('${tempDir.path}/bad_cover.png');
        await tempFile.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);
      });
      addTearDown(() => tempDir.delete(recursive: true));

      final repo = _FakeWorkspaceManagementRepo();
      final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));
      final uploadService = _FakeMediaUploadService(shouldFail: true);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: BlocProvider.value(
              value: cubit,
              child: ProjectSettingsScreen(
                project: _sampleProject(),
                isLeader: true,
                currentUserId: 'leader_1',
                mediaUploadService: uploadService,
                imagePickerOverride: () async => tempFile.path,
                onOpenHandoffs: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.scrollUntilVisible(
        find.text('Change Image'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.text('Change Image'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final coverBtn = find.descendant(
        of: find.byType(ProjectCoverUploadCard),
        matching: find.byType(OutlinedButton),
      );
      await tester.ensureVisible(coverBtn);
      await tester.pump();
      await tester.tap(coverBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final saveBtn = find.text('Save Cover');
      await tester.ensureVisible(saveBtn);
      await tester.pump();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(uploadService.uploadCalls, 1);
      expect(repo.lastProjectId, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Project Appearance'), findsOneWidget);
      await cubit.close();
    },
  );
}
