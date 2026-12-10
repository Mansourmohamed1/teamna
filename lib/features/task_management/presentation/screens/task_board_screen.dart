import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_detail_screen.dart';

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
  });
  final ProjectWorkspaceModel project;
  final TaskCubit cubit;
  final bool onlyAssignedToCurrentUser;
  final bool embedded;
  final List<ProjectMemberProfile> members;
  @override
  State<TaskBoardScreen> createState() => _TaskBoardScreenState();
}

class _TaskBoardScreenState extends State<TaskBoardScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  ProjectTaskStatus? _status;
  ProjectTaskPriority? _priority;
  ProjectTaskType? _type;
  String get _userId => FirebaseAuth.instance.currentUser?.uid ?? '';
  bool get _isPrimaryLeader => widget.project.createdByUserId == _userId;
  bool get _canManage {
    final member = widget.project.members[_userId];
    return _isPrimaryLeader ||
        member?.role == 'leader' ||
        (member?.leadershipRole == 'coLeader' &&
            (member?.permissions['manageTasks'] ?? false));
  }

  bool get _canCreate {
    final member = widget.project.members[_userId];
    return _canManage ||
        (member?.leadershipRole == 'coLeader' &&
            (member?.permissions['createTasks'] ?? false));
  }

  @override
  void initState() {
    super.initState();
    widget.cubit.watchTasks(widget.project.id);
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
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.cubit,
    child: widget.embedded
        ? _buildBoard(context)
        : Scaffold(
            backgroundColor: AppColors.backgroundColor,
            appBar: MainAppBar(title: 'Task Board'),
            body: _buildBoard(context),
          ),
  );

  Widget _buildBoard(BuildContext context) => BlocBuilder<TaskCubit, TaskState>(
    builder: (context, state) {
      final scopedTasks = state.tasks
          .where(
            (task) =>
                !widget.onlyAssignedToCurrentUser || task.assigneeId == _userId,
          )
          .toList();
      final tasks = scopedTasks
          .where(
            (task) =>
                (_status == null || task.status == _status) &&
                (_priority == null || task.priority == _priority) &&
                (_type == null || task.type == _type) &&
                '${task.title} ${task.description}'.toLowerCase().contains(
                  _query.toLowerCase(),
                ),
          )
          .toList();
      return Column(
        children: [
          _BoardHeader(
            title: widget.onlyAssignedToCurrentUser ? 'My Tasks' : 'Tasks',
            total: scopedTasks.length,
            canCreate: _canCreate,
            onCreate: _showCreateTask,
          ),
          _TaskStatistics(
            tasks: scopedTasks,
            selectedStatus: _status,
            onSelected: (status) => setState(() => _status = status),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search tasks',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _TaskFilterBar(
            status: _status,
            onStatusChanged: (status) => setState(() => _status = status),
            hasExtraFilters: _priority != null || _type != null,
            onOpenFilters: _openFilters,
            onClear: () => setState(() {
              _status = null;
              _priority = null;
              _type = null;
              _query = '';
              _searchController.clear();
            }),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: state.loading
                ? const Center(child: CircularProgressIndicator())
                : state.error != null
                ? _ErrorState(
                    message: state.error!,
                    onRetry: () => widget.cubit.watchTasks(widget.project.id),
                  )
                : tasks.isEmpty
                ? const _EmptyState()
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppDesign.padding,
                      4,
                      AppDesign.padding,
                      96,
                    ),
                    children: _status == null
                        ? ProjectTaskStatus.values
                              .map(
                                (status) => _TaskColumn(
                                  title: _label(status.name),
                                  tasks: tasks
                                      .where((task) => task.status == status)
                                      .toList(),
                                  project: widget.project,
                                  allTasks: scopedTasks,
                                  onTap: _openTask,
                                  members: widget.members,
                                  compactEmpty: true,
                                ),
                              )
                              .where((column) => !column.isEmpty)
                              .toList()
                        : [
                            _TaskColumn(
                              title: _label(_status!.name),
                              tasks: tasks,
                              project: widget.project,
                              allTasks: scopedTasks,
                              onTap: _openTask,
                              members: widget.members,
                            ),
                          ],
                  ),
          ),
        ],
      );
    },
  );

  Future<void> _openFilters() async {
    final selection = await showModalBottomSheet<_TaskFilterSelection>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _TaskFilterSheet(priority: _priority, type: _type),
    );
    if (selection != null && mounted) {
      setState(() {
        _priority = selection.priority;
        _type = selection.type;
      });
    }
  }

  void _openTask(ProjectTaskModel task) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => TaskDetailScreen(
        project: widget.project,
        task: task,
        canManage: _canManage,
        members: widget.members,
      ),
    ),
  );
  void _showCreateTask() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CreateTaskSheet(
      project: widget.project,
      userId: _userId,
      cubit: widget.cubit,
      members: widget.members,
    ),
  );
  String _label(String value) => value
      .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match.group(0)}')
      .replaceFirstMapped(
        RegExp(r'^.'),
        (match) => match.group(0)!.toUpperCase(),
      );
}

class _TaskColumn extends StatelessWidget {
  const _TaskColumn({
    required this.title,
    required this.tasks,
    required this.project,
    required this.allTasks,
    required this.onTap,
    required this.members,
    this.compactEmpty = false,
  });
  final String title;
  final List<ProjectTaskModel> tasks;
  final ProjectWorkspaceModel project;
  final List<ProjectTaskModel> allTasks;
  final ValueChanged<ProjectTaskModel> onTap;
  final List<ProjectMemberProfile> members;
  final bool compactEmpty;
  bool get isEmpty => tasks.isEmpty && compactEmpty;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title · ${tasks.length}',
          style: TextStyles.body.copyWith(color: AppColors.primaryColor),
        ),
        const SizedBox(height: 8),
        if (tasks.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Nothing in this status yet',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.greyColor),
            ),
          )
        else
          ...tasks.map(
            (task) => _TaskCard(
              task: task,
              project: project,
              allTasks: allTasks,
              onTap: onTap,
              members: members,
            ),
          ),
      ],
    ),
  );
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.project,
    required this.allTasks,
    required this.onTap,
    required this.members,
  });
  final ProjectTaskModel task;
  final ProjectWorkspaceModel project;
  final List<ProjectTaskModel> allTasks;
  final ValueChanged<ProjectTaskModel> onTap;
  final List<ProjectMemberProfile> members;

  @override
  Widget build(BuildContext context) {
    final member = _findMember(task.assigneeId);
    final photoUrl = member?.profile?.photoUrl;
    final dueLabel = task.dueDate == null
        ? 'No due date'
        : '${task.dueDate!.day}/${task.dueDate!.month}/${task.dueDate!.year}';
    final isOverdue =
        task.dueDate != null &&
        task.dueDate!.isBefore(DateTime.now()) &&
        task.status != ProjectTaskStatus.done;
    final subtasks = allTasks
        .where((item) => item.parentTaskId == task.id)
        .toList();
    final completed = subtasks
        .where((item) => item.status == ProjectTaskStatus.done)
        .length;
    final statusColor = _statusColor(task.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => onTap(task),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primaryColor.withValues(alpha: .07),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: .035),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _statusLabel(task.status),
                      style: TextStyles.caption2.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    _TaskBadge(
                      label: task.priority.name,
                      color: _priorityColor(task.priority)
                          .withValues(alpha: .13),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: AppColors.greyColor,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.body.copyWith(
                    color: AppColors.blackColor,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                if (task.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    task.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      color: AppColors.greyColor,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    _TaskBadge(
                      label: task.type.name,
                      color: AppColors.lightPurpleColor,
                    ),
                    const Spacer(),
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.lightPurpleColor,
                      backgroundImage: photoUrl == null || photoUrl.isEmpty
                          ? null
                          : NetworkImage(photoUrl),
                      child: photoUrl == null || photoUrl.isEmpty
                          ? Text(
                              member?.displayName.substring(0, 1) ?? '?',
                              style: TextStyles.caption2.copyWith(
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        member == null ? 'Unassigned' : member.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.greyColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if (subtasks.isNotEmpty) ...[
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Icon(
                        Icons.checklist_rounded,
                        size: 16,
                        color: AppColors.greyColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$completed/${subtasks.length} subtasks',
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.greyColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(completed / subtasks.length * 100).round()}%',
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      value: completed / subtasks.length,
                      backgroundColor: AppColors.primaryColor.withValues(
                        alpha: .08,
                      ),
                      valueColor: AlwaysStoppedAnimation(AppColors.greenColor),
                    ),
                  ),
                ],
                const SizedBox(height: 13),
                Container(
                  height: 1,
                  color: AppColors.primaryColor.withValues(alpha: .07),
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: isOverdue
                          ? AppColors.redColor
                          : AppColors.greyColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dueLabel,
                      style: TextStyles.caption2.copyWith(
                        color: isOverdue
                            ? AppColors.redColor
                            : AppColors.greyColor,
                        fontWeight: isOverdue
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    if (isOverdue) ...[
                      const SizedBox(width: 6),
                      _TaskBadge(
                        label: 'Overdue',
                        color: AppColors.redColor.withValues(alpha: .12),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ProjectMemberProfile? _findMember(String? userId) {
    if (userId == null) return null;
    for (final member in members) {
      if (member.userId == userId) return member;
    }
    return null;
  }

  Color _priorityColor(ProjectTaskPriority priority) => switch (priority) {
    ProjectTaskPriority.low => AppColors.greenColor,
    ProjectTaskPriority.medium => AppColors.purple500,
    ProjectTaskPriority.high => AppColors.orangeColor,
    ProjectTaskPriority.urgent => AppColors.redColor,
  };
  Color _statusColor(ProjectTaskStatus status) => switch (status) {
    ProjectTaskStatus.todo => AppColors.purple500,
    ProjectTaskStatus.inProgress => AppColors.orangeColor,
    ProjectTaskStatus.inReview => AppColors.greenColor,
    ProjectTaskStatus.blocked => AppColors.redColor,
    ProjectTaskStatus.done => AppColors.greenColor,
  };
  String _statusLabel(ProjectTaskStatus status) => switch (status) {
    ProjectTaskStatus.todo => 'To do',
    ProjectTaskStatus.inProgress => 'In progress',
    ProjectTaskStatus.inReview => 'In review',
    ProjectTaskStatus.blocked => 'Blocked',
    ProjectTaskStatus.done => 'Done',
  };
}

class _TaskBadge extends StatelessWidget {
  const _TaskBadge({required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyles.caption2.copyWith(
        color: AppColors.primaryColor,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _TaskStatistics extends StatelessWidget {
  const _TaskStatistics({
    required this.tasks,
    required this.selectedStatus,
    required this.onSelected,
  });
  final List<ProjectTaskModel> tasks;
  final ProjectTaskStatus? selectedStatus;
  final ValueChanged<ProjectTaskStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final counts = {
      for (final status in ProjectTaskStatus.values)
        status: tasks.where((task) => task.status == status).length,
    };
    final items = <_TaskMetric>[
      _TaskMetric('All', tasks.length, AppColors.primaryColor, null),
      _TaskMetric(
        'To do',
        counts[ProjectTaskStatus.todo]!,
        AppColors.purple500,
        ProjectTaskStatus.todo,
      ),
      _TaskMetric(
        'Active',
        counts[ProjectTaskStatus.inProgress]!,
        AppColors.orangeColor,
        ProjectTaskStatus.inProgress,
      ),
      _TaskMetric(
        'Review',
        counts[ProjectTaskStatus.inReview]!,
        AppColors.greenColor,
        ProjectTaskStatus.inReview,
      ),
      _TaskMetric(
        'Blocked',
        counts[ProjectTaskStatus.blocked]!,
        AppColors.redColor,
        ProjectTaskStatus.blocked,
      ),
      _TaskMetric(
        'Done',
        counts[ProjectTaskStatus.done]!,
        AppColors.greenColor,
        ProjectTaskStatus.done,
      ),
    ];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          final selected = selectedStatus == item.status;
          return InkWell(
            onTap: () => onSelected(item.status),
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: selected
                    ? item.color.withValues(alpha: .13)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? item.color.withValues(alpha: .55)
                      : AppColors.primaryColor.withValues(alpha: .07),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${item.count}',
                    style: TextStyles.caption.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.blackColor,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    item.label,
                    style: TextStyles.caption2.copyWith(
                      color: selected ? item.color : AppColors.greyColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TaskMetric {
  const _TaskMetric(this.label, this.count, this.color, this.status);
  final String label;
  final int count;
  final Color color;
  final ProjectTaskStatus? status;
}

class _TaskFilterBar extends StatelessWidget {
  const _TaskFilterBar({
    required this.status,
    required this.onStatusChanged,
    required this.hasExtraFilters,
    required this.onOpenFilters,
    required this.onClear,
  });
  final ProjectTaskStatus? status;
  final ValueChanged<ProjectTaskStatus?> onStatusChanged;
  final bool hasExtraFilters;
  final VoidCallback onOpenFilters;
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
      children: [
        _StatusChoice(
          label: 'All',
          selected: status == null,
          onTap: () => onStatusChanged(null),
        ),
        ...ProjectTaskStatus.values.map(
          (value) => _StatusChoice(
            label: _label(value),
            selected: status == value,
            onTap: () => onStatusChanged(value),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: OutlinedButton.icon(
            onPressed: onOpenFilters,
            icon: Icon(
              Icons.tune_rounded,
              size: 17,
              color: hasExtraFilters
                  ? AppColors.primaryColor
                  : AppColors.greyColor,
            ),
            label: Text(hasExtraFilters ? 'Filtered' : 'Filters'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryColor,
              side: BorderSide(
                color: hasExtraFilters
                    ? AppColors.primaryColor
                    : AppColors.primaryColor.withValues(alpha: .16),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        if (hasExtraFilters || status != null)
          TextButton(onPressed: onClear, child: const Text('Clear')),
      ],
    ),
  );
  String _label(ProjectTaskStatus value) => switch (value) {
    ProjectTaskStatus.todo => 'To do',
    ProjectTaskStatus.inProgress => 'Active',
    ProjectTaskStatus.inReview => 'Review',
    ProjectTaskStatus.blocked => 'Blocked',
    ProjectTaskStatus.done => 'Done',
  };
}

class _StatusChoice extends StatelessWidget {
  const _StatusChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.primaryColor,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.primaryColor,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected
            ? Colors.transparent
            : AppColors.primaryColor.withValues(alpha: .12),
      ),
    ),
  );
}

class _TaskFilterSelection {
  const _TaskFilterSelection({this.priority, this.type});
  final ProjectTaskPriority? priority;
  final ProjectTaskType? type;
}

class _TaskFilterSheet extends StatefulWidget {
  const _TaskFilterSheet({this.priority, this.type});
  final ProjectTaskPriority? priority;
  final ProjectTaskType? type;
  @override
  State<_TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<_TaskFilterSheet> {
  late ProjectTaskPriority? _priority = widget.priority;
  late ProjectTaskType? _type = widget.type;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Wrap(
        runSpacing: 14,
        children: [
          Text(
            'Filter tasks',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Text('Narrow the current project task list.'),
          DropdownButtonFormField<ProjectTaskPriority?>(
            initialValue: _priority,
            decoration: const InputDecoration(
              labelText: 'Priority',
              filled: true,
              fillColor: Colors.white,
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any priority')),
              ...ProjectTaskPriority.values.map(
                (value) =>
                    DropdownMenuItem(value: value, child: Text(value.name)),
              ),
            ],
            onChanged: (value) => setState(() => _priority = value),
          ),
          DropdownButtonFormField<ProjectTaskType?>(
            initialValue: _type,
            decoration: const InputDecoration(
              labelText: 'Task type',
              filled: true,
              fillColor: Colors.white,
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any type')),
              ...ProjectTaskType.values.map(
                (value) =>
                    DropdownMenuItem(value: value, child: Text(value.name)),
              ),
            ],
            onChanged: (value) => setState(() => _type = value),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    _TaskFilterSelection(priority: _priority, type: _type),
                  ),
                  child: const Text('Apply filters'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _BoardHeader extends StatelessWidget {
  const _BoardHeader({
    required this.title,
    required this.total,
    required this.canCreate,
    required this.onCreate,
  });
  final String title;
  final int total;
  final bool canCreate;
  final VoidCallback onCreate;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppDesign.padding, 18, AppDesign.padding, 14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyles.title2.copyWith(
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$total ${total == 1 ? 'task' : 'tasks'} · Keep your team moving',
                style: TextStyles.caption2.copyWith(color: AppColors.greyColor),
              ),
            ],
          ),
        ),
        if (canCreate)
          FilledButton.icon(
            onPressed: onCreate,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Create task'),
          ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.primaryColor.withValues(alpha: .08),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.lightPurpleColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.task_alt_outlined,
                color: AppColors.primaryColor,
                size: 30,
              ),
            ),
            const SizedBox(height: 13),
            Text(
              'Nothing to show here',
              style: TextStyles.body.copyWith(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Try a different status or clear the active filters.',
              textAlign: TextAlign.center,
              style: TextStyles.caption2.copyWith(
                color: AppColors.greyColor,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 38,
            color: AppColors.orangeColor,
          ),
          const SizedBox(height: 12),
          Text(
            'Tasks could not be loaded',
            style: TextStyles.body.copyWith(color: AppColors.primaryColor),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyles.caption2.copyWith(color: AppColors.greyColor),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class _CreateTaskSheet extends StatefulWidget {
  const _CreateTaskSheet({
    required this.project,
    required this.userId,
    required this.cubit,
    required this.members,
  });
  final ProjectWorkspaceModel project;
  final String userId;
  final TaskCubit cubit;
  final List<ProjectMemberProfile> members;
  @override
  State<_CreateTaskSheet> createState() => _CreateTaskSheetState();
}

class _CreateTaskSheetState extends State<_CreateTaskSheet> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  ProjectTaskType _type = ProjectTaskType.task;
  ProjectTaskPriority _priority = ProjectTaskPriority.medium;
  String? _assigneeId;
  DateTime? _dueDate;
  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      decoration: const BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Create task',
                        style: TextStyles.title2.copyWith(
                          color: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Plan the next piece of work for your team.',
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.greyColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              children: [
                _FormLabel('TASK DETAILS'),
                TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _formInput(
                    'Task title',
                    'e.g. Build the profile onboarding flow',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _description,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _formInput(
                    'Description',
                    'Add useful context, acceptance notes, or links',
                  ),
                ),
                const SizedBox(height: 20),
                _FormLabel('WORKFLOW'),
                DropdownButtonFormField<ProjectTaskType>(
                  initialValue: _type,
                  decoration: _formInput('Task type', ''),
                  items: ProjectTaskType.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _type = value!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ProjectTaskPriority>(
                  initialValue: _priority,
                  decoration: _formInput('Priority', ''),
                  items: ProjectTaskPriority.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _priority = value!),
                ),
                DropdownButtonFormField<String?>(
                  initialValue: _assigneeId,
                  decoration: _formInput('Assign to', ''),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Unassigned'),
                    ),
                    ...widget.members.map(
                      (member) => DropdownMenuItem<String?>(
                        value: member.userId,
                        child: Text(
                          '${member.displayName} · ${member.subtitle}',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _assigneeId = value),
                ),
                const SizedBox(height: 20),
                _FormLabel('SCHEDULE'),
                OutlinedButton.icon(
                  onPressed: _pickDueDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(
                    _dueDate == null
                        ? 'Set due date'
                        : 'Due ${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}',
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              12 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: widget.cubit.state.submitting
                        ? null
                        : () async {
                            if (_title.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Add a task title to continue.',
                                  ),
                                ),
                              );
                              return;
                            }
                            await widget.cubit.createTask(
                              ProjectTaskModel(
                                id: '',
                                projectId: widget.project.id,
                                title: _title.text,
                                description: _description.text,
                                type: _type,
                                priority: _priority,
                                status: ProjectTaskStatus.todo,
                                reporterId: widget.userId,
                                assigneeId: _assigneeId,
                                dueDate: _dueDate,
                                createdAt: null,
                                updatedAt: null,
                              ),
                            );
                            if (mounted && widget.cubit.state.error == null) {
                              Navigator.of(this.context).pop();
                            }
                          },
                    child: Text(
                      widget.cubit.state.submitting
                          ? 'Creating…'
                          : 'Create task',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  InputDecoration _formInput(String label, String hint) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: AppColors.primaryColor.withValues(alpha: .08),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.primaryColor, width: 1.4),
    ),
  );

  Future<void> _pickDueDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (selected != null && mounted) {
      setState(() => _dueDate = selected);
    }
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyles.caption2.copyWith(
        color: AppColors.greyColor,
        fontWeight: FontWeight.w700,
        letterSpacing: .7,
      ),
    ),
  );
}
