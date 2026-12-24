import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/service_locator.dart';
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

class DeveloperWorkspaceScreen extends StatefulWidget {
  const DeveloperWorkspaceScreen({
    super.key,
    required this.project,
    this.overviewCubit,
    this.workspaceCubit,
    this.taskCubit,
    this.currentUserId,
  });

  final ProjectWorkspaceModel project;
  final WorkspaceOverviewCubit? overviewCubit;
  final WorkspaceManagementCubit? workspaceCubit;
  final TaskCubit? taskCubit;
  final String? currentUserId;

  @override
  State<DeveloperWorkspaceScreen> createState() =>
      _DeveloperWorkspaceScreenState();
}

class _DeveloperWorkspaceScreenState extends State<DeveloperWorkspaceScreen> {
  int selectedTab = 0;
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
      _workspaceCubit.watchWorkspace(widget.project.id);
    }

    _ownsOverviewCubit = widget.overviewCubit == null;
    _overviewCubit = widget.overviewCubit ?? sl<WorkspaceOverviewCubit>();

    if (_ownsOverviewCubit) {
      _overviewCubit.start(
        initialProject: widget.project,
        currentUserId: _userId,
        isLeader: false,
      );
    }
  }

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  String _roleLabel(
    ProjectWorkspaceModel project, [
    List<ProjectMemberProfile> liveMembers = const [],
  ]) {
    final member = WorkspacePermissionPolicy.resolveMember(
      project,
      liveMembers,
      _userId,
    );
    final roleText = member?.membership.role.trim() ?? '';
    if (roleText.isNotEmpty) {
      return roleText;
    }
    return 'Developer';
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
        BlocProvider.value(value: _overviewCubit),
        BlocProvider.value(value: _workspaceCubit),
      ],
      child: BlocBuilder<WorkspaceOverviewCubit, WorkspaceOverviewState>(
        builder: (context, overviewState) {
          final activeProject = overviewState is WorkspaceOverviewLoaded
              ? overviewState.summary.project
              : widget.project;

          return BlocBuilder<
            WorkspaceManagementCubit,
            WorkspaceManagementState
          >(
            builder: (context, mgmtState) {
              final pendingHandoffsCount = mgmtState.handoffs
                  .where(
                    (h) =>
                        h.status == WorkspaceHandoffStatus.pending &&
                        (h.initiatorId == _userId || h.receiverId == _userId),
                  )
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
                          isLeaderRole: false,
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
                            labels: const [
                              'Overview',
                              'Team',
                              'My Tasks',
                              'Handoffs',
                            ],
                            icons: const [
                              Icons.dashboard_outlined,
                              Icons.groups_outlined,
                              Icons.task_alt_rounded,
                              Icons.swap_horiz_rounded,
                            ],
                            badgeCounts: {
                              if (pendingHandoffsCount > 0)
                                3: pendingHandoffsCount,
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
                            onOpenTeam: () {
                              setState(() => selectedTab = 1);
                            },
                            onOpenBoard: (filterIndex) {
                              setState(() {
                                selectedTab = 2;
                                if (filterIndex != null) {
                                  selectedBoardFilter = filterIndex;
                                  _boardFilterTrigger++;
                                }
                              });
                            },
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 1,
                          child: BlocBuilder<TaskCubit, TaskState>(
                            bloc: _taskCubit,
                            builder: (context, taskState) => WorkspaceTeam(
                              showManagementActions: false,
                              project: activeProject,
                              currentUserId: _userId,
                              projectTasks: taskState.tasks,
                            ),
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 2,
                          child: TaskBoardScreen(
                            project: activeProject,
                            cubit: _taskCubit,
                            onlyAssignedToCurrentUser: true,
                            embedded: true,
                            members: mgmtState.members,
                            currentUserId: _userId,
                            statusFilterIndex: selectedBoardFilter,
                            statusFilterTrigger: _boardFilterTrigger,
                          ),
                        ),
                        _tabSlot(
                          active: selectedTab == 3,
                          child: WorkspaceHandoffs(
                            project: activeProject,
                            taskCubit: _taskCubit,
                            isLeader: false,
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
                    final member = WorkspacePermissionPolicy.resolveMember(
                      project,
                      members,
                      _userId,
                    );
                    return ProjectSettingsScreen(
                      project: project,
                      isLeader: WorkspacePermissionPolicy.canEditProject(
                        project,
                        member,
                        _userId,
                      ),
                      canManageRecruitment:
                          WorkspacePermissionPolicy.canManageRecruitment(
                            project,
                            member,
                            _userId,
                          ),
                      canManageRoles: WorkspacePermissionPolicy.canManageRoles(
                        project,
                        member,
                        _userId,
                      ),
                      currentUserId: _userId,
                      onOpenHandoffs: () {
                        Navigator.of(context).pop();
                        if (mounted) setState(() => selectedTab = 3);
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
