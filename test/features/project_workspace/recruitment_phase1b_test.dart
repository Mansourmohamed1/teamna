import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_settings_screen.dart';

class _FakeRepo implements WorkspaceManagementRepository {
  String? lastProjectId;
  Map<String, dynamic>? lastChanges;

  @override
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) async {
    lastProjectId = projectId;
    lastChanges = changes;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'legacy project without recruitment fields defaults to open when published',
    () {
      final model = ProjectWorkspaceModel.fromMap({
        'id': 'p_legacy',
        'projectName': 'Legacy',
        'status': 'published',
        'totalOpenSeats': 2,
      });
      expect(model.recruitmentStatus, 'open');
      expect(model.allowFriendInvites, isTrue);
      expect(
        model.effectiveRecruitmentStateAt(DateTime.now().toUtc()),
        EffectiveRecruitmentState.open,
      );
      expect(
        model.isAcceptingPublicApplicationsAt(DateTime.now().toUtc()),
        isTrue,
      );
    },
  );

  test(
    'legacy acceptingApplications false closes an otherwise open project',
    () {
      final model = ProjectWorkspaceModel.fromMap({
        'id': 'p_legacy_closed',
        'projectName': 'Legacy closed',
        'status': 'published',
        'recruitmentStatus': 'open',
        'acceptingApplications': false,
        'totalOpenSeats': 2,
      });

      expect(
        model.effectiveRecruitmentStateAt(DateTime.utc(2026)),
        EffectiveRecruitmentState.closed,
      );
      expect(
        model.isAcceptingPublicApplicationsAt(DateTime.utc(2026)),
        isFalse,
      );
      expect(model.toMap()['acceptingApplications'], isFalse);
    },
  );

  test('effective recruitment states: scheduled, open, paused, closed, and boundaries', () {
    final now = DateTime.utc(2026, 6, 10, 12, 0);
    final opens = DateTime.utc(2026, 6, 11, 12, 0);
    final deadline = DateTime.utc(2026, 6, 20, 12, 0);

    final scheduled = ProjectWorkspaceModel(
      id: 'p1',
      projectName: 'P1',
      projectUrl: '',
      problemStatement: '',
      domainId: 'edtech',
      status: 'published',
      recruitmentStatus: 'open',
      recruitmentOpensAt: opens,
      recruitmentDeadline: deadline,
      allowFriendInvites: true,
      createdByUserId: 'u1',
      techStack: const [],
      totalOpenSeats: 2,
      commitment: const ProjectCommitmentModel(
        durationType: 'preset',
        durationWeeks: 8,
        requireExitHandoff: false,
        term: 'learning',
        weeklyHours: 5,
      ),
      members: const {},
      requiredRoles: const {},
    );

    expect(
      scheduled.effectiveRecruitmentStateAt(now),
      EffectiveRecruitmentState.scheduled,
    );
    expect(scheduled.isAcceptingPublicApplicationsAt(now), isFalse);

    // At exact opening time -> open
    expect(
      scheduled.effectiveRecruitmentStateAt(opens),
      EffectiveRecruitmentState.open,
    );
    expect(scheduled.isAcceptingPublicApplicationsAt(opens), isTrue);

    // At exact deadline -> closed
    expect(
      scheduled.effectiveRecruitmentStateAt(deadline),
      EffectiveRecruitmentState.closed,
    );
    expect(scheduled.isAcceptingPublicApplicationsAt(deadline), isFalse);

    // Paused -> blocks applications
    final paused = ProjectWorkspaceModel.fromMap({
      ...scheduled.toMap(),
      'recruitmentStatus': 'paused',
    });
    expect(
      paused.effectiveRecruitmentStateAt(opens),
      EffectiveRecruitmentState.paused,
    );
    expect(paused.isAcceptingPublicApplicationsAt(opens), isFalse);

    // Closed public recruitment preserves allowFriendInvites = true
    final closed = ProjectWorkspaceModel.fromMap({
      ...scheduled.toMap(),
      'recruitmentStatus': 'closed',
      'allowFriendInvites': true,
    });
    expect(closed.isAcceptingPublicApplicationsAt(opens), isFalse);
    expect(closed.allowFriendInvites, isTrue);

    // Completed / Archived projects block applications
    final archived = ProjectWorkspaceModel.fromMap({
      ...scheduled.toMap(),
      'status': 'archived',
    });
    expect(
      archived.effectiveRecruitmentStateAt(opens),
      EffectiveRecruitmentState.closed,
    );
    expect(archived.isAcceptingPublicApplicationsAt(opens), isFalse);
  });

  test('UTC Timestamp round-trip preserves UTC instant', () {
    final opensLocal = DateTime(2026, 7, 1, 15, 30);
    final opensUtc = opensLocal.toUtc();
    final model = ProjectWorkspaceModel.fromMap({
      'id': 'p_tz',
      'projectName': 'TZ',
      'status': 'published',
      'recruitmentOpensAt': Timestamp.fromDate(opensUtc),
    });
    expect(model.recruitmentOpensAt?.isUtc, isTrue);
    expect(model.recruitmentOpensAt, opensUtc);
  });

  testWidgets(
    'ProjectSettingsScreen renders Public Recruitment controls and pauses recruitment',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = _FakeRepo();
      final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));

      final project = ProjectWorkspaceModel(
        id: 'proj_rec',
        projectName: 'Recruit App',
        projectUrl: '',
        problemStatement: 'Desc',
        domainId: 'edtech',
        status: 'published',
        recruitmentStatus: 'open',
        allowFriendInvites: true,
        createdByUserId: 'leader_1',
        techStack: const [],
        totalOpenSeats: 2,
        commitment: const ProjectCommitmentModel(
          durationType: 'preset',
          durationWeeks: 8,
          requireExitHandoff: false,
          term: 'learning',
          weeklyHours: 5,
        ),
        members: const {},
        requiredRoles: const {
          'backend': ProjectRequiredRoleModel(
            category: 'engineering',
            filledSeats: 0,
            subtitle: 'Backend services',
            title: 'Backend Developer',
            totalSeats: 2,
          ),
        },
      );

      await tester.pumpWidget(
        ScreenUtilInit(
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
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Recruitment open'), findsOneWidget);
      final recruitmentSettings = find.text('Recruitment settings');
      await tester.scrollUntilVisible(
        recruitmentSettings,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(recruitmentSettings, findsOneWidget);
      await tester.tap(recruitmentSettings);
      await tester.pumpAndSettle();
      expect(find.text('Edit Recruitment Settings'), findsOneWidget);

      await tester.tap(find.text('Paused'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      // The screen owns an active workspace stream and may keep a frame
      // scheduled. Pump the dialog transition instead of waiting for global
      // animation quiescence.
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Save recruitment settings?'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(seconds: 3));

      expect(repo.lastProjectId, 'proj_rec');
      expect(repo.lastChanges?['recruitmentStatus'], 'paused');
      expect(repo.lastChanges?['allowFriendInvites'], isTrue);
      await tester.pump(const Duration(seconds: 3));
      await cubit.close();
    },
  );
}
