import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/leader_workspace_application_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/views/leader_applicants_view.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/data/repo/workspace_management_repository_impl.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_settings_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_handoffs.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_overview.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_team.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_shell_header.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_tabs.dart';
import 'package:t2mna/features/task_management/data/repositories/task_repository_impl.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_board_screen.dart';
import 'package:t2mna/features/project_chat/presentation/project_chat_fab.dart';

/// Route arguments for opening a particular leader-workspace section.
class LeaderWorkspaceRouteArguments {
  const LeaderWorkspaceRouteArguments({
    required this.project,
    this.initialTab = 0,
  });

  final ProjectWorkspaceModel project;
  final int initialTab;
}

class LeaderWorkspaceScreen extends StatefulWidget {
  const LeaderWorkspaceScreen({
    super.key,
    required this.project,
    this.overviewCubit,
    this.workspaceCubit,
    this.taskCubit,
    this.applicationCubit,
    this.profileCubitBuilder,
    this.currentUserId,
    this.initialTab = 0,
  });

  final ProjectWorkspaceModel project;
  final WorkspaceOverviewCubit? overviewCubit;
  final WorkspaceManagementCubit? workspaceCubit;
  final TaskCubit? taskCubit;
  final LeaderWorkspaceApplicationCubit? applicationCubit;
  final UserProfileCubit Function()? profileCubitBuilder;
  final String? currentUserId;
  final int initialTab;

  @override
  State<LeaderWorkspaceScreen> createState() => _LeaderWorkspaceScreenState();
}

class _LeaderWorkspaceScreenState extends State<LeaderWorkspaceScreen> {
  late int selectedTab;
  int? selectedBoardFilter;
  int _boardFilterTrigger = 0;

  late final TaskCubit _taskCubit;
  late final bool _ownsTaskCubit;

  late final WorkspaceManagementCubit _workspaceCubit;
  late final bool _ownsWorkspaceCubit;

  late final WorkspaceOverviewCubit _overviewCubit;
  late final bool _ownsOverviewCubit;

  @override
  void initState() {
    super.initState();
    selectedTab = widget.initialTab.clamp(0, 4);

    _ownsTaskCubit = widget.taskCubit == null;
    _taskCubit =
        widget.taskCubit ?? TaskCubit(TaskUseCases(TaskRepositoryImpl()));

    _ownsWorkspaceCubit = widget.workspaceCubit == null;
    _workspaceCubit =
        widget.workspaceCubit ??
        WorkspaceManagementCubit(
          WorkspaceManagementUseCases(WorkspaceManagementRepositoryImpl()),
        );
    if (_ownsWorkspaceCubit) {
      _workspaceCubit.watchWorkspace(
        widget.project.id,
        watchApplications: _canManageApplications(widget.project),
      );
    }

    _ownsOverviewCubit = widget.overviewCubit == null;
    _overviewCubit = widget.overviewCubit ?? sl<WorkspaceOverviewCubit>();

    final userId = _userId.isNotEmpty
        ? _userId
        : widget.project.createdByUserId;

    if (_ownsOverviewCubit) {
      _overviewCubit.start(
        initialProject: widget.project,
        currentUserId: userId,
        // The overview loads pending applications only for reviewers. A
        // co-leader can use this route without the application permission, so
        // route membership must not be treated as review authorization.
        isLeader: _canManageApplications(widget.project),
      );
    }
  }

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  bool _isPrimaryLeader(ProjectWorkspaceModel project) =>
      WorkspacePermissionPolicy.isPrimaryLeader(project, _userId);

  bool _canManageApplications(
    ProjectWorkspaceModel project, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    final member = WorkspacePermissionPolicy.resolveMember(
      project,
      liveMembers,
      _userId,
    );
    return WorkspacePermissionPolicy.canManageApplications(
      project,
      member,
      _userId,
    );
  }

  bool _canEditProject(
    ProjectWorkspaceModel project, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    final member = WorkspacePermissionPolicy.resolveMember(
      project,
      liveMembers,
      _userId,
    );
    return WorkspacePermissionPolicy.canEditProject(project, member, _userId);
  }

  bool _canManageRoles(
    ProjectWorkspaceModel project, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    final member = WorkspacePermissionPolicy.resolveMember(
      project,
      liveMembers,
      _userId,
    );
    return WorkspacePermissionPolicy.canManageRoles(project, member, _userId);
  }

  bool _canManageRecruitment(
    ProjectWorkspaceModel project, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    final member = WorkspacePermissionPolicy.resolveMember(
      project,
      liveMembers,
      _userId,
    );
    return WorkspacePermissionPolicy.canManageRecruitment(
      project,
      member,
      _userId,
    );
  }

  String _roleLabel(
    ProjectWorkspaceModel project, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    if (_isPrimaryLeader(project)) return 'Leader';
    final liveMember = WorkspacePermissionPolicy.resolveMember(
      project,
      liveMembers,
      _userId,
    );
    if (liveMember?.isCoLeader == true) return 'Co-leader';
    final roleText = liveMember?.membership.role.trim() ?? '';
    if (roleText.isNotEmpty) return roleText;
    return 'Leader';
  }

  @override
  void dispose() {
    if (_ownsOverviewCubit) {
      _overviewCubit.close();
    }
    if (_ownsTaskCubit) {
      _taskCubit.close();
    }
    if (_ownsWorkspaceCubit) {
      _workspaceCubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _workspaceCubit),
        BlocProvider.value(value: _overviewCubit),
      ],
      child: BlocBuilder<WorkspaceOverviewCubit, WorkspaceOverviewState>(
        builder: (context, overviewState) {
          final activeProject = overviewState is WorkspaceOverviewLoaded
              ? overviewState.summary.project
              : widget.project;
          final overviewPendingApps = overviewState is WorkspaceOverviewLoaded
              ? overviewState.summary.pendingApplicationsCount
              : 0;

          return BlocBuilder<
            WorkspaceManagementCubit,
            WorkspaceManagementState
          >(
            builder: (context, mgmtState) {
              final mgmtPendingApps = mgmtState.applications
                  .where((a) => a.status.toLowerCase() == 'pending')
                  .length;
              final pendingAppsCount = mgmtState.applications.isNotEmpty
                  ? mgmtPendingApps
                  : overviewPendingApps;
              final pendingHandoffsCount = mgmtState.handoffs
                  .where((h) => h.status == WorkspaceHandoffStatus.pending)
                  .length;

              return TeamnaHomeBackground(
                child: Scaffold(
                  floatingActionButton: ProjectChatFab(
                    project: activeProject,
                    uid: _userId,
                  ),
                  backgroundColor: Colors.transparent,
                  body: NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) => [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: WorkspaceCollapsingHeroDelegate(
                          project: activeProject,
                          roleLabel: _roleLabel(
                            activeProject,
                            mgmtState.members,
                          ),
                          isLeaderRole: true,
                          showShare: true,
                          topPadding: MediaQuery.paddingOf(context).top,
                          onSettingsTap: () =>
                              _openSettings(activeProject, mgmtState.members),
                        ),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: WorkspaceTabsSliverDelegate(
                          height: 50,
                          child: WorkspaceTabs(
                            selectedIndex: selectedTab,
                            icons: const [
                              Icons.dashboard_outlined,
                              Icons.inbox_outlined,
                              Icons.groups_outlined,
                              Icons.view_kanban_outlined,
                              Icons.swap_horiz_rounded,
                            ],
                            badgeCounts: {
                              if (pendingAppsCount > 0) 1: pendingAppsCount,
                              if (pendingHandoffsCount > 0)
                                4: pendingHandoffsCount,
                            },
                            onChanged: (index) {
                              setState(() => selectedTab = index);
                            },
                          ),
                        ),
                      ),
                    ],
                    body: IndexedStack(
                      index: selectedTab,
                      children: [
                        _tabSlot(
                          active: selectedTab == 0,
                          child: WorkspaceOverview(
                            project: activeProject,
                            onOpenApplications: () =>
                                setState(() => selectedTab = 1),
                            onOpenTeam: () => setState(() => selectedTab = 2),
                            onOpenBoard: (filterIndex) => setState(() {
                              selectedTab = 3;
                              if (filterIndex != null) {
                                selectedBoardFilter = filterIndex;
                                _boardFilterTrigger++;
                              }
                            }),
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 1,
                          child: LeaderApplicantsView(
                            project: activeProject,
                            canManageApplications: _canManageApplications(
                              activeProject,
                              mgmtState.members,
                            ),
                            applicationCubit: widget.applicationCubit,
                            profileCubitBuilder: widget.profileCubitBuilder,
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 2,
                          child: BlocBuilder<TaskCubit, TaskState>(
                            bloc: _taskCubit,
                            builder: (context, taskState) => WorkspaceTeam(
                              project: activeProject,
                              currentUserId: _userId,
                              projectTasks: taskState.tasks,
                            ),
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 3,
                          child: TaskBoardScreen(
                            project: activeProject,
                            cubit: _taskCubit,
                            embedded: true,
                            members: mgmtState.members,
                            currentUserId: _userId,
                            statusFilterIndex: selectedBoardFilter,
                            statusFilterTrigger: _boardFilterTrigger,
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 4,
                          child: WorkspaceHandoffs(
                            project: activeProject,
                            taskCubit: _taskCubit,
                            isLeader: true,
                            currentUserId: _userId,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _tabSlot({required bool active, required Widget child}) {
    if (active) {
      return TickerMode(enabled: true, child: child);
    }
    return PrimaryScrollController.none(
      child: TickerMode(enabled: false, child: child),
    );
  }

  void _openSettings(
    ProjectWorkspaceModel activeProject, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _workspaceCubit),
            BlocProvider.value(value: _overviewCubit),
          ],
          child: BlocBuilder<WorkspaceOverviewCubit, WorkspaceOverviewState>(
            builder: (context, overview) =>
                BlocBuilder<WorkspaceManagementCubit, WorkspaceManagementState>(
                  builder: (context, management) {
                    final project = overview is WorkspaceOverviewLoaded
                        ? overview.summary.project
                        : activeProject;
                    final members = management.loading
                        ? liveMembers
                        : management.members;
                    return ProjectSettingsScreen(
                      project: project,
                      isLeader: _canEditProject(project, members),
                      canManageRecruitment: _canManageRecruitment(
                        project,
                        members,
                      ),
                      canManageRoles: _canManageRoles(project, members),
                      currentUserId: _userId,
                      onOpenHandoffs: () {
                        Navigator.of(context).pop();
                        if (mounted) setState(() => selectedTab = 4);
                      },
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }
}
