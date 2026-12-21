import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/theme/app_colors.dart';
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

              return Scaffold(
                floatingActionButton: ProjectChatFab(
                  project: activeProject,
                  uid: _userId,
                ),
                backgroundColor: AppColors.backgroundColor,
                body: TeamnaHomeBackground(
                  child: Column(
                    children: [
                      WorkspaceShellHeader(
                        project: activeProject,
                        roleLabel: _roleLabel(activeProject, mgmtState.members),
                        isLeaderRole: false,
                        onSettingsTap: () => _openSettings(activeProject),
                      ),
                      WorkspaceTabs(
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
                          if (pendingHandoffsCount > 0) 3: pendingHandoffsCount,
                        },
                        onChanged: (index) {
                          setState(() => selectedTab = index);
                        },
                      ),
                      Expanded(
                        child: IndexedStack(
                          index: selectedTab,
                          children: [
                            WorkspaceOverview(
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
                            BlocBuilder<TaskCubit, TaskState>(
                              bloc: _taskCubit,
                              builder: (context, taskState) => WorkspaceTeam(
                                showManagementActions: false,
                                project: activeProject,
                                currentUserId: _userId,
                                projectTasks: taskState.tasks,
                              ),
                            ),
                            TaskBoardScreen(
                              project: activeProject,
                              cubit: _taskCubit,
                              onlyAssignedToCurrentUser: true,
                              embedded: true,
                              members: mgmtState.members,
                              currentUserId: _userId,
                              statusFilterIndex: selectedBoardFilter,
                              statusFilterTrigger: _boardFilterTrigger,
                            ),
                            WorkspaceHandoffs(
                              project: activeProject,
                              taskCubit: _taskCubit,
                              isLeader: false,
                              currentUserId: _userId,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _openSettings(ProjectWorkspaceModel activeProject) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _workspaceCubit,
          child: ProjectSettingsScreen(
            project: activeProject,
            isLeader: false,
            currentUserId: _userId,
            onOpenHandoffs: () {
              setState(() => selectedTab = 3);
            },
          ),
        ),
      ),
    );
  }
}
