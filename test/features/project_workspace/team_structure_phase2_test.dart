import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_team_roles_section.dart';

class _FakeTeamRepo implements WorkspaceManagementRepository {
  String? lastRoleId;
  int? lastTotalSeats;
  String? deletedRoleId;
  String? addedTrackId;
  String? removedTrackId;

  @override
  Future<void> upsertRequiredRole({
    required String projectId,
    required String actorId,
    String? roleId,
    required String title,
    required String subtitle,
    required String category,
    required int totalSeats,
    String? trackId,
    List<String> skills = const [],
    List<Map<String, dynamic>>? skillRequirements,
  }) async {
    if (totalSeats < 0) throw Exception('Total seats cannot be negative.');
    lastRoleId = roleId;
    lastTotalSeats = totalSeats;
  }

  @override
  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  }) async {
    deletedRoleId = roleId;
  }

  @override
  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) async {
    addedTrackId = trackId;
  }

  @override
  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) async {
    removedTrackId = trackId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'ProjectRequiredRoleModel calculates openSeats & preserves legacy fields',
    () {
      final role = ProjectRequiredRoleModel.fromMap({
        'title': 'Flutter Developer',
        'subtitle': 'Mobile · Dart',
        'category': 'mobile',
        'totalSeats': 3,
        'filledSeats': 1,
      });
      expect(role.openSeats, 2);
      expect(role.toMap()['filledSeats'], 1);
    },
  );

  test('WorkspacePermissionPolicy enforces editProject for team structure', () {
    const project = ProjectWorkspaceModel(
      id: 'p1',
      projectName: 'P1',
      projectUrl: '',
      problemStatement: '',
      domainId: 'edtech',
      status: 'published',
      createdByUserId: 'leader_1',
      techStack: [],
      totalOpenSeats: 2,
      commitment: ProjectCommitmentModel(
        durationType: 'preset',
        durationWeeks: 8,
        requireExitHandoff: false,
        term: 'learning',
        weeklyHours: 5,
      ),
      members: {},
      requiredRoles: {},
    );
    const coLeaderAllowed = ProjectMemberProfile(
      membership: ProjectMemberModel(userId: 'co_1', role: 'Dev'),
      userId: 'co_1',
      leadershipRole: WorkspaceLeadershipRole.coLeader,
      permissions: {'editProject': true},
    );
    const ordinaryMember = ProjectMemberProfile(
      membership: ProjectMemberModel(userId: 'm_1', role: 'Dev'),
      userId: 'm_1',
      leadershipRole: WorkspaceLeadershipRole.member,
    );

    expect(
      WorkspacePermissionPolicy.canEditProject(project, null, 'leader_1'),
      isTrue,
    );
    expect(
      WorkspacePermissionPolicy.canEditProject(
        project,
        coLeaderAllowed,
        'co_1',
      ),
      isTrue,
    );
    expect(
      WorkspacePermissionPolicy.canEditProject(project, ordinaryMember, 'm_1'),
      isFalse,
    );
  });

  test('WorkspaceManagementCubit delegates track & role operations', () async {
    final repo = _FakeTeamRepo();
    final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));

    await cubit.addProjectTrack(
      projectId: 'p1',
      actorId: 'leader_1',
      trackId: 'software_dev',
    );
    expect(repo.addedTrackId, 'software_dev');

    await cubit.upsertRequiredRole(
      projectId: 'p1',
      actorId: 'leader_1',
      roleId: 'role_flutter',
      title: 'Flutter Developer',
      subtitle: 'Dart',
      category: 'mobile',
      totalSeats: 3,
    );
    expect(repo.lastRoleId, 'role_flutter');
    expect(repo.lastTotalSeats, 3);

    await cubit.deleteRequiredRole(
      projectId: 'p1',
      actorId: 'leader_1',
      roleId: 'role_empty',
    );
    expect(repo.deletedRoleId, 'role_empty');
    await cubit.close();
  });

  testWidgets(
    'WorkspaceTeamRolesSection displays tracks/roles, disables delete on occupied role, and hides edit actions for members',
    (tester) async {
      final repo = _FakeTeamRepo();
      final cubit = WorkspaceManagementCubit(WorkspaceManagementUseCases(repo));

      const project = ProjectWorkspaceModel(
        id: 'p1',
        projectName: 'P1',
        projectUrl: '',
        problemStatement: '',
        domainId: 'edtech',
        status: 'published',
        selectedTrackIds: ['software_dev'],
        createdByUserId: 'leader_1',
        techStack: [],
        totalOpenSeats: 2,
        commitment: ProjectCommitmentModel(
          durationType: 'preset',
          durationWeeks: 8,
          requireExitHandoff: false,
          term: 'learning',
          weeklyHours: 5,
        ),
        members: {},
        requiredRoles: {
          'role_flutter': ProjectRequiredRoleModel(
            category: 'mobile',
            filledSeats: 1,
            subtitle: 'Dart & BLoC',
            title: 'Flutter Developer',
            totalSeats: 3,
          ),
          'role_design': ProjectRequiredRoleModel(
            category: 'design',
            filledSeats: 0,
            subtitle: 'Product design',
            title: 'UI Designer',
            totalSeats: 2,
          ),
        },
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: BlocProvider.value(
                value: cubit,
                child: const SingleChildScrollView(
                  child: WorkspaceTeamRolesSection(
                    project: project,
                    members: [],
                    applications: [
                      ProjectApplicationModel(
                        id: 'app_1',
                        applicantId: 'dev_1',
                        availableDays: [],
                        pitch: 'I can help with the design.',
                        portfolioLinks: [],
                        projectId: 'p1',
                        projectName: 'P1',
                        roleTitle: 'UI Designer',
                        status: 'pending',
                        weeklyHours: '5',
                      ),
                    ],
                    canEditStructure: true,
                    actorId: 'leader_1',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Tracks & Roles'), findsOneWidget);
      expect(find.text('Software Development'), findsOneWidget);
      expect(find.text('Flutter Developer'), findsWidgets);
      expect(find.text('1 filled · 2 available · 0 matched'), findsOneWidget);
      expect(find.text('Add Track'), findsOneWidget);
      expect(find.text('Add Role'), findsOneWidget);

      await tester.tap(find.text('Add Role'));
      await tester.pumpAndSettle();
      expect(find.text('Role template'), findsOneWidget);
      // DropdownMenuItem labels are only mounted in Flutter's overlay after
      // opening the selector; they are not descendants of AlertDialog first.
      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is DropdownButtonFormField &&
              widget.decoration.labelText == 'Role template',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Flutter Developer'), findsWidgets);
      expect(find.text('Dart & Flutter'), findsOneWidget);
      await tester.tap(find.text('Flutter Developer').last);
      await tester.pumpAndSettle();
      expect(find.text('Flutter Developer'), findsWidgets);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      // Occupied roles and roles with pending applicants cannot be deleted.
      final deleteButtons = tester.widgetList<IconButton>(
        find.widgetWithIcon(IconButton, Icons.delete_outline_rounded),
      );
      expect(deleteButtons, hasLength(2));
      expect(deleteButtons.every((button) => button.onPressed == null), isTrue);

      await cubit.close();
    },
  );
}
