import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_information_editor.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_settings_screen.dart';

class _FakeWorkspaceManagementRepo implements WorkspaceManagementRepository {
  String? lastProjectId;
  Map<String, dynamic>? lastChanges;
  String? lastActorId;
  int updateCalls = 0;
  Exception? errorToThrow;

  @override
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) async {
    updateCalls++;
    if (errorToThrow != null) throw errorToThrow!;
    lastProjectId = projectId;
    lastChanges = changes;
    lastActorId = actorId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LiveWorkspaceManagementCubit extends WorkspaceManagementCubit {
  _LiveWorkspaceManagementCubit(super.useCases);

  void publishMembers(List<ProjectMemberProfile> members) {
    emit(state.copyWith(loading: false, members: members));
  }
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

ProjectWorkspaceModel _sampleProject({
  String? coverImageUrl,
  String projectName = 'Teamna Workspace',
  String problemStatement = 'Streamline team collaboration',
  String domainId = 'edtech',
  String status = 'published',
}) {
  return ProjectWorkspaceModel(
    id: 'proj_123',
    projectName: projectName,
    projectUrl: 'https://t2mna.app/p/proj_123',
    problemStatement: problemStatement,
    domainId: domainId,
    status: status,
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
  testWidgets('Team settings refreshes membership while its route is open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cubit = _LiveWorkspaceManagementCubit(
      WorkspaceManagementUseCases(_FakeWorkspaceManagementRepo()),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: AppTheme.light,
          home: BlocProvider<WorkspaceManagementCubit>.value(
            value: cubit,
            child: ProjectSettingsScreen(
              project: _sampleProject(),
              isLeader: true,
              currentUserId: 'leader_1',
              onOpenHandoffs: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final destination = find.text('Team & roles');
    await tester.ensureVisible(destination);
    await tester.pumpAndSettle();
    await tester.tap(destination);
    await tester.pumpAndSettle();
    expect(find.text('0 Members'), findsOneWidget);
    cubit.publishMembers([
      ProjectMemberProfile.fromFirestore(
        userId: 'member_1',
        membership: {'role': 'Developer'},
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('1 Members'), findsOneWidget);
    expect(find.text('0 Members'), findsNothing);
  });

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
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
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
      final projectInfo = find.text('Project information');
      await tester.scrollUntilVisible(
        projectInfo,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(projectInfo);
      await tester.pumpAndSettle();
      expect(find.byType(ProjectInformationEditor), findsOneWidget);
      expect(find.text('Edit project information'), findsOneWidget);
      expect(find.text('Teamna Workspace'), findsOneWidget);

      await tester.tap(find.text('Upload cover'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Custom cover selected'), findsOneWidget);

      await tester.tap(find.text('Save changes'));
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
    'ProjectSettingsScreen rebases untouched fields when the project snapshot refreshes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final cubit = WorkspaceManagementCubit(
        WorkspaceManagementUseCases(_FakeWorkspaceManagementRepo()),
      );
      Widget screen(ProjectWorkspaceModel project) => ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: AppTheme.light,
          home: BlocProvider.value(
            value: cubit,
            child: ProjectSettingsScreen(
              project: project,
              isLeader: true,
              currentUserId: 'leader_1',
              onOpenHandoffs: () {},
            ),
          ),
        ),
      );

      await tester.pumpWidget(screen(_sampleProject()));
      await tester.pump();
      expect(find.text('Teamna Workspace'), findsWidgets);

      await tester.pumpWidget(
        screen(
          _sampleProject(
            projectName: 'Updated workspace name',
            problemStatement: 'Updated project summary',
            domainId: 'health',
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Updated workspace name'), findsWidgets);
      expect(find.text('Teamna Workspace'), findsNothing);
      expect(find.text('Updated project summary'), findsOneWidget);
      await cubit.close();
    },
  );

  testWidgets(
    'ProjectSettingsScreen preserves form & skips updateProject when cover upload fails',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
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

      final projectInfo = find.text('Project information');
      await tester.scrollUntilVisible(
        projectInfo,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(projectInfo);
      await tester.pumpAndSettle();
      expect(find.byType(ProjectInformationEditor), findsOneWidget);
      final uploadCover = find.text('Upload cover');
      await tester.ensureVisible(uploadCover);
      await tester.pumpAndSettle();
      await tester.tap(uploadCover);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final saveChanges = find.text('Save changes');
      await tester.ensureVisible(saveChanges);
      await tester.tap(saveChanges);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(uploadService.uploadCalls, 1);
      expect(repo.lastProjectId, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectInformationEditor), findsOneWidget);
      expect(find.text('Teamna Workspace'), findsOneWidget);
      await cubit.close();
    },
  );

  testWidgets('Commitment editor keeps entered values after a failed save', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeWorkspaceManagementRepo()
      ..errorToThrow = Exception('Permission denied');
    final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));
    addTearDown(cubit.close);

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
              mediaUploadService: _FakeMediaUploadService(),
              onOpenHandoffs: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final commitment = find.text('Commitment & timeline');
    await tester.ensureVisible(commitment);
    await tester.tap(commitment);
    await tester.pumpAndSettle();
    expect(find.text('Edit Commitment & Timeline'), findsOneWidget);

    final save = find.text('Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Permission denied'), findsOneWidget);
    expect(find.text('Edit Commitment & Timeline'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      '10',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller?.text,
      '8',
    );
  });

  testWidgets('Project status editor reports a failed persistence attempt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeWorkspaceManagementRepo()
      ..errorToThrow = Exception('Write rejected');
    final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));
    addTearDown(cubit.close);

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
              mediaUploadService: _FakeMediaUploadService(),
              onOpenHandoffs: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final status = find.text('Project status');
    await tester.scrollUntilVisible(
      status,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(status);
    await tester.pumpAndSettle();
    await tester.tap(status);
    await tester.pumpAndSettle();
    expect(find.text('Change Project Status'), findsOneWidget);

    await tester.tap(find.text('ACTIVE'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Write rejected'), findsOneWidget);
    expect(find.text('Change Project Status'), findsOneWidget);
    expect(repo.lastProjectId, isNull);
  });

  testWidgets('completed project status stays terminal in Project Settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeWorkspaceManagementRepo();
    final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: AppTheme.light,
          home: BlocProvider.value(
            value: cubit,
            child: ProjectSettingsScreen(
              project: _sampleProject(status: 'completed'),
              isLeader: true,
              currentUserId: 'leader_1',
              onOpenHandoffs: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final status = find.text('Project status');
    await tester.scrollUntilVisible(
      status,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(status);
    await tester.pumpAndSettle();
    await tester.tap(status);
    await tester.pumpAndSettle();

    expect(find.text('Change Project Status'), findsNothing);
    expect(
      find.textContaining('Completed projects stay in history.'),
      findsOneWidget,
    );
    expect(repo.lastProjectId, isNull);
  });

  testWidgets(
    'archive confirms once and closes recruitment after persistence',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeWorkspaceManagementRepo();
      final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));
      addTearDown(cubit.close);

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
                onOpenHandoffs: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final archive = find.text('Archive project');
      await tester.scrollUntilVisible(
        archive,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(archive);
      await tester.pumpAndSettle();
      await tester.tap(archive);
      await tester.pumpAndSettle();
      expect(find.text('Archive Project?'), findsOneWidget);

      await tester.tap(find.text('Archive Project'));
      await tester.pumpAndSettle();

      expect(repo.updateCalls, 1);
      expect(repo.lastProjectId, 'proj_123');
      expect(repo.lastActorId, 'leader_1');
      expect(repo.lastChanges, containsPair('status', 'archived'));
      expect(repo.lastChanges, containsPair('recruitmentStatus', 'closed'));
      expect(find.text('Restore project'), findsOneWidget);
    },
  );
}
