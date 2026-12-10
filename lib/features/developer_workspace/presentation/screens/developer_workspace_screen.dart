import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/mark_blocked_sheet.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_board.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_handoffs.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_overview.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_tabs.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_team.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_board_screen.dart';
import 'package:t2mna/features/task_management/data/repositories/task_repository_impl.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/features/project_workspace/data/repo/workspace_management_repository_impl.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_settings_screen.dart';

class DeveloperWorkspaceScreen extends StatefulWidget {
  const DeveloperWorkspaceScreen({
    super.key,
    required this.project,
    this.overviewCubit,
    this.currentUserId,
  });

  final ProjectWorkspaceModel project;
  final WorkspaceOverviewCubit? overviewCubit;
  final String? currentUserId;

  @override
  State<DeveloperWorkspaceScreen> createState() =>
      _DeveloperWorkspaceScreenState();
}

class _DeveloperWorkspaceScreenState extends State<DeveloperWorkspaceScreen> {
  int selectedTab = 0;
  late final TaskCubit _taskCubit = TaskCubit(
    TaskUseCases(TaskRepositoryImpl()),
  );
  late final WorkspaceManagementCubit _workspaceCubit =
      WorkspaceManagementCubit(
        WorkspaceManagementUseCases(WorkspaceManagementRepositoryImpl()),
      )..watchWorkspace(widget.project.id);
  int selectedBoardFilter = 2;
  late final WorkspaceOverviewCubit _overviewCubit;
  late final bool _ownsOverviewCubit;

  @override
  void initState() {
    super.initState();
    _ownsOverviewCubit = widget.overviewCubit == null;
    _overviewCubit = widget.overviewCubit ?? sl<WorkspaceOverviewCubit>();
    final userId =
        widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

    if (widget.overviewCubit == null) {
      _overviewCubit.start(
        initialProject: widget.project,
        currentUserId: userId,
        isLeader: false,
      );
    }
  }

  @override
  void dispose() {
    if (_ownsOverviewCubit) {
      _overviewCubit.close();
    }
    super.dispose();
  }

  @override
  void dispose() {
    _taskCubit.close();
    _workspaceCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: MainAppBar(
        title: 'Developer Workspace',
        action: IconButton(
          onPressed: _openSettings,
          icon: const Icon(Icons.settings_outlined),
        ),
      ),

      body: BlocProvider.value(
        value: _workspaceCubit,
        child: Column(
          children: [
            WorkspaceTabs(
              selectedIndex: selectedTab,
              labels: const ['Overview', 'Team', 'My Tasks', 'Handoffs'],
              onChanged: (index) {
                setState(() => selectedTab = index);
              },
            ),
            Expanded(
              child: IndexedStack(
                index: selectedTab,
                children: [
                  WorkspaceOverview(
                    project: widget.project,
                    taskCubit: _taskCubit,
                    isLeader: false,
                    onOpenTab: (tab) => setState(() => selectedTab = tab),
                    onOpenSettings: _openSettings,
                  ),
                  WorkspaceTeam(
                    showManagementActions: false,
                    project: widget.project,
                  ),
                  BlocBuilder<
                    WorkspaceManagementCubit,
                    WorkspaceManagementState
                  >(
                    builder: (context, state) => TaskBoardScreen(
                      project: widget.project,
                      cubit: _taskCubit,
                      onlyAssignedToCurrentUser: true,
                      embedded: true,
                      members: state.members,
                    ),
                  ),
                  WorkspaceHandoffs(
                    project: widget.project,
                    taskCubit: _taskCubit,
                    isLeader: false,
                  ),
                ],
              ),
            ),
    return BlocProvider.value(
      value: _overviewCubit,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: MainAppBar(
          title: 'Developer Workspace',
          action: const Icon(Icons.settings),
        ),
        body: Column(
          children: [
            WorkspaceTabs(
              selectedIndex: selectedTab,
              labels: const ['Overview', 'Team', 'Board', 'Handoffs'],
              onChanged: (index) => setState(() => selectedTab = index),
            ),
            Expanded(
              child: IndexedStack(
                index: selectedTab,
                children: [
                  WorkspaceOverview(
                    project: widget.project,
                    onOpenTeam: () => setState(() => selectedTab = 1),
                    onOpenBoard: (filterIndex) => setState(() {
                      selectedTab = 2;
                      if (filterIndex != null) {
                        selectedBoardFilter = filterIndex;
                      }
                    }),
                  ),
                  WorkspaceTeam(
                    onMessage: _showMessage,
                    showManagementActions: false,
                  ),
                  WorkspaceBoard(
                    tasks: tasks,
                    selectedFilter: selectedBoardFilter,
                    onFilterChanged: (index) =>
                        setState(() => selectedBoardFilter = index),
                    onTaskChanged: () => setState(() {}),
                    onBlockTask: _showBlockSheet,
                  ),
                  const WorkspaceHandoffs(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSettings() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BlocProvider.value(
        value: _workspaceCubit,
        child: ProjectSettingsScreen(
          project: widget.project,
          isLeader: false,
          onOpenHandoffs: () => setState(() => selectedTab = 3),
        ),
      ),
    ),
  );
}
