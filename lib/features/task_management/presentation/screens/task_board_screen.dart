import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_detail_screen.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_card.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_filter_sheet.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_form_sheet.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class TaskBoardArguments {
  const TaskBoardArguments({
    required this.project,
    this.onlyAssignedToCurrentUser = false,
  });

  final ProjectWorkspaceModel project;
  final bool onlyAssignedToCurrentUser;
}

class TaskBoardScreen extends StatefulWidget {
  const TaskBoardScreen({
    super.key,
    required this.project,
    required this.cubit,
    this.onlyAssignedToCurrentUser = false,
    this.embedded = false,
    this.members = const [],
    this.currentUserId,
    this.statusFilterIndex,
    this.statusFilterTrigger = 0,
  });

  final ProjectWorkspaceModel project;
  final TaskCubit cubit;
  final bool onlyAssignedToCurrentUser;
  final bool embedded;
  final List<ProjectMemberProfile> members;
  final String? currentUserId;
  final int? statusFilterIndex;
  final int statusFilterTrigger;

  @override
  State<TaskBoardScreen> createState() => _TaskBoardScreenState();
}

class _TaskBoardScreenState extends State<TaskBoardScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  ProjectTaskStatus? _status;
  ProjectTaskPriority? _priority;
  ProjectTaskType? _type;
  String? _assigneeId;
  TaskDueDateFilter _dueDateFilter = TaskDueDateFilter.all;

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  ProjectMemberProfile? get _resolvedMember =>
      WorkspacePermissionPolicy.resolveMember(
        widget.project,
        widget.members,
        _userId,
      );

  bool get _canManage => WorkspacePermissionPolicy.canManageTasks(
    widget.project,
    _resolvedMember,
    _userId,
  );

  bool get _canCreate => WorkspacePermissionPolicy.canCreateTasks(
    widget.project,
    _resolvedMember,
    _userId,
  );

  bool get _canAssign => WorkspacePermissionPolicy.canAssignTasks(
    widget.project,
    _resolvedMember,
    _userId,
  );

  bool get _hasExtraFilters =>
      _priority != null ||
      _type != null ||
      _assigneeId != null ||
      _dueDateFilter != TaskDueDateFilter.all;

  @override
  void initState() {
    super.initState();
    if (widget.statusFilterIndex != null) {
      _status = TaskVisuals.statusFromBoardFilterIndex(
        widget.statusFilterIndex,
      );
    }
    widget.cubit.watchTasks(widget.project.id);
  }

  @override
  void didUpdateWidget(covariant TaskBoardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statusFilterTrigger != widget.statusFilterTrigger &&
        widget.statusFilterIndex != null) {
      setState(() {
        _status = TaskVisuals.statusFromBoardFilterIndex(
          widget.statusFilterIndex,
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (!widget.embedded) {
      widget.cubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: widget.cubit,
      child: widget.embedded
          ? _buildBoard(context)
          : Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              extendBodyBehindAppBar: true,
              appBar: MainAppBar(
                title: widget.onlyAssignedToCurrentUser
                    ? 'My Tasks'
                    : 'Task Board',
                showAction: false,
              ),
              body: TeamnaHomeBackground(
                child: MainAppBarContent(child: _buildBoard(context)),
              ),
            ),
    );
  }

  Widget _buildBoard(BuildContext context) {
    return BlocBuilder<TaskCubit, TaskState>(
      builder: (context, state) {
        final scopedTasks = state.tasks
            .where(
              (task) =>
                  !widget.onlyAssignedToCurrentUser ||
                  task.assigneeId == _userId,
            )
            .toList();

        final q = _query.trim().toLowerCase();
        final filteredTasks = scopedTasks.where((task) {
          if (_status != null && task.status != _status) return false;
          if (_priority != null && task.priority != _priority) return false;
          if (_type != null && task.type != _type) return false;
          if (_assigneeId != null) {
            if (_assigneeId!.isEmpty) {
              if (task.assigneeId != null && task.assigneeId!.isNotEmpty) {
                return false;
              }
            } else if (task.assigneeId != _assigneeId) {
              return false;
            }
          }
          if (!_dueDateFilter.matches(task)) return false;

          if (q.isEmpty) return true;
          final assigneeName =
              TaskVisuals.findMember(
                widget.members,
                task.assigneeId,
              )?.displayName ??
              '';
          final haystack = '${task.title} ${task.description} $assigneeName'
              .toLowerCase();
          return haystack.contains(q);
        }).toList();

        final statusCounts = {
          for (final status in ProjectTaskStatus.values)
            status: scopedTasks.where((t) => t.status == status).length,
        };

        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDesign.padding,
                14.h,
                AppDesign.padding,
                10.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkspaceSectionHeader(
                    title: widget.onlyAssignedToCurrentUser
                        ? 'My Tasks'
                        : 'Tasks',
                    subtitle:
                        '${widget.project.projectName} · ${scopedTasks.length} active',
                    count: scopedTasks.length,
                    trailing: _canCreate
                        ? WorkspacePrimaryButton(
                            label: 'New Task',
                            icon: Icons.add_rounded,
                            compact: true,
                            fullWidth: false,
                            onPressed: _showCreateTask,
                          )
                        : null,
                  ),
                  SizedBox(height: 12.h),
                  WorkspaceSearchField(
                    controller: _searchController,
                    query: _query,
                    hintText: 'Search tasks or assignee...',
                    onChanged: (value) => setState(() => _query = value),
                    onFilterTap: _openFilters,
                    hasActiveFilter: _hasExtraFilters,
                  ),
                ],
              ),
            ),
            WorkspaceFilterPillBar<ProjectTaskStatus?>(
              padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
              selectedValue: _status,
              onSelected: (value) => setState(() => _status = value),
              items: [
                WorkspaceFilterItem<ProjectTaskStatus?>(
                  value: null,
                  label: 'All',
                  count: scopedTasks.length,
                ),
                ...ProjectTaskStatus.values.map(
                  (status) => WorkspaceFilterItem<ProjectTaskStatus?>(
                    value: status,
                    label: TaskVisuals.statusLabel(status),
                    count: statusCounts[status] ?? 0,
                    dotColor: TaskVisuals.statusColor(status, context: context),
                  ),
                ),
              ],
            ),
            if (_hasExtraFilters || _status != null) ...[
              SizedBox(height: 8.h),
              _ActiveFiltersStrip(
                priority: _priority,
                type: _type,
                assigneeName: _assigneeId == null
                    ? null
                    : (_assigneeId!.isEmpty
                          ? 'Unassigned'
                          : TaskVisuals.findMember(
                                  widget.members,
                                  _assigneeId,
                                )?.displayName ??
                                'Member'),
                dueDateFilter: _dueDateFilter,
                onClear: _clearAllFilters,
              ),
            ],
            SizedBox(height: 10.h),
            Expanded(
              child: state.loading && state.tasks.isEmpty
                  ? WorkspaceLoadingSkeleton(
                      showAvatar: false,
                      padding: EdgeInsets.fromLTRB(
                        AppDesign.padding,
                        4.h,
                        AppDesign.padding,
                        96.h,
                      ),
                    )
                  : state.error != null && state.tasks.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(AppDesign.padding),
                      child: WorkspaceErrorState(
                        title: 'Tasks Could Not Be Loaded',
                        message: state.error!,
                        onRetry: () =>
                            widget.cubit.watchTasks(widget.project.id),
                      ),
                    )
                  : filteredTasks.isEmpty
                  ? _buildEmpty(scopedTasks.isEmpty)
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppDesign.padding,
                        4.h,
                        AppDesign.padding,
                        96.h,
                      ),
                      children: _status == null
                          ? ProjectTaskStatus.values.map((status) {
                              final columnTasks = filteredTasks
                                  .where((task) => task.status == status)
                                  .toList();
                              if (columnTasks.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return _TaskColumn(
                                status: status,
                                tasks: columnTasks,
                                allTasks: scopedTasks,
                                members: widget.members,
                                onTap: _openTask,
                              );
                            }).toList()
                          : [
                              _TaskColumn(
                                status: _status!,
                                tasks: filteredTasks,
                                allTasks: scopedTasks,
                                members: widget.members,
                                onTap: _openTask,
                              ),
                            ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmpty(bool noTasksAtAll) {
    final hasFilters =
        _status != null || _hasExtraFilters || _query.trim().isNotEmpty;
    return ListView(
      padding: EdgeInsets.all(AppDesign.padding),
      children: [
        SizedBox(height: 20.h),
        WorkspaceEmptyState(
          icon: Icons.task_alt_outlined,
          title: noTasksAtAll ? 'No Tasks Yet' : 'No Matching Tasks',
          subtitle: noTasksAtAll
              ? (widget.onlyAssignedToCurrentUser
                    ? 'Tasks assigned to you in this project will appear here.'
                    : (_canCreate
                          ? 'Create the first task to start organizing project deliverables.'
                          : 'Tasks created by your project leader will appear here.'))
              : 'Try adjusting your search or clearing the active filters.',
          actionLabel: hasFilters
              ? 'Clear Filters'
              : (noTasksAtAll && _canCreate ? 'Create Task' : null),
          onAction: hasFilters
              ? _clearAllFilters
              : (noTasksAtAll && _canCreate ? _showCreateTask : null),
        ),
      ],
    );
  }

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {
      _status = null;
      _priority = null;
      _type = null;
      _assigneeId = null;
      _dueDateFilter = TaskDueDateFilter.all;
      _query = '';
    });
  }

  Future<void> _openFilters() async {
    final selection = await TaskFilterSheet.show(
      context,
      members: widget.members,
      priority: _priority,
      type: _type,
      assigneeId: _assigneeId,
      dueDateFilter: _dueDateFilter,
      showAssigneeFilter: !widget.onlyAssignedToCurrentUser,
    );
    if (selection != null && mounted) {
      setState(() {
        _priority = selection.priority;
        _type = selection.type;
        _assigneeId = selection.assigneeId;
        _dueDateFilter = selection.dueDateFilter;
      });
    }
  }

  void _openTask(ProjectTaskModel task) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskDetailScreen(
          project: widget.project,
          task: task,
          canManage: _canManage,
          canAssign: _canAssign,
          members: widget.members,
          currentUserId: _userId,
        ),
      ),
    );
  }

  void _showCreateTask() {
    String? submissionFailure;
    TaskFormSheet.showCreate(
      context,
      project: widget.project,
      userId: _userId,
      members: widget.members,
      canAssignOthers: _canAssign,
      failureMessage: () => submissionFailure ?? widget.cubit.state.error,
      onSubmit: (task) async {
        submissionFailure = null;
        if (widget.cubit.state.submitting) {
          submissionFailure =
              'Another task update is in progress. Try again shortly.';
          return false;
        }
        await widget.cubit.createTask(task);
        if (!mounted) return false;
        submissionFailure = widget.cubit.state.error;
        return submissionFailure == null;
      },
    );
  }
}

class _TaskColumn extends StatelessWidget {
  const _TaskColumn({
    required this.status,
    required this.tasks,
    required this.allTasks,
    required this.members,
    required this.onTap,
  });

  final ProjectTaskStatus status;
  final List<ProjectTaskModel> tasks;
  final List<ProjectTaskModel> allTasks;
  final List<ProjectMemberProfile> members;
  final ValueChanged<ProjectTaskModel> onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = TaskVisuals.statusColor(status, context: context);
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9.w,
                height: 9.w,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                TaskVisuals.statusLabel(status),
                style: WorkspaceTokens.sectionTitleStyle(context: context),
              ),
              SizedBox(width: 8.w),
              WorkspaceTagPill(
                label: '${tasks.length}',
                color: statusColor,
                backgroundColor: TaskVisuals.statusSoftColor(
                  status,
                  context: context,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          ...tasks.map(
            (task) => TaskCard(
              task: task,
              allTasks: allTasks,
              members: members,
              onTap: () => onTap(task),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFiltersStrip extends StatelessWidget {
  const _ActiveFiltersStrip({
    required this.priority,
    required this.type,
    required this.assigneeName,
    required this.dueDateFilter,
    required this.onClear,
  });

  final ProjectTaskPriority? priority;
  final ProjectTaskType? type;
  final String? assigneeName;
  final TaskDueDateFilter dueDateFilter;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (priority != null)
        WorkspaceTagPill(
          label: 'Priority: ${TaskVisuals.priorityLabel(priority!)}',
          color: TaskVisuals.priorityColor(priority!),
          backgroundColor: TaskVisuals.prioritySoftColor(
            priority!,
            context: context,
          ),
        ),
      if (type != null)
        WorkspaceTagPill(label: 'Type: ${TaskVisuals.typeLabel(type!)}'),
      if (dueDateFilter != TaskDueDateFilter.all)
        WorkspaceTagPill(label: dueDateFilter.label),
      if (assigneeName != null)
        WorkspaceTagPill(label: 'Assignee: $assigneeName'),
    ];

    if (chips.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: chips
                    .map(
                      (c) => Padding(
                        padding: EdgeInsetsDirectional.only(end: 6.w),
                        child: c,
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Clear',
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: AppColors.redColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
