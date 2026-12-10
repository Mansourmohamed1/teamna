import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/repositories/task_repository_impl.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.project,
    required this.task,
    required this.canManage,
    this.members = const [],
  });
  final ProjectWorkspaceModel project;
  final ProjectTaskModel task;
  final bool canManage;
  final List<ProjectMemberProfile> members;
  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late final TaskUseCases _useCases = TaskUseCases(TaskRepositoryImpl());
  late ProjectTaskModel _task = widget.task;
  StreamSubscription<List<TaskCommentModel>>? _commentsSubscription;
  StreamSubscription<List<TaskActivityModel>>? _activitySubscription;
  StreamSubscription<List<ProjectTaskModel>>? _tasksSubscription;
  final _commentController = TextEditingController();
  List<TaskCommentModel> _comments = const [];
  List<TaskActivityModel> _activity = const [];
  List<ProjectTaskModel> _subtasks = const [];
  String? _error;
  bool _submitting = false;
  String get _userId => FirebaseAuth.instance.currentUser?.uid ?? '';
  bool get _canChangeStatus => widget.canManage || _task.assigneeId == _userId;

  @override
  void initState() {
    super.initState();
    _commentsSubscription = _useCases
        .watchComments(widget.project.id, _task.id)
        .listen((items) {
          if (mounted) setState(() => _comments = items);
        }, onError: _setError);
    _activitySubscription = _useCases
        .watchActivity(widget.project.id, _task.id)
        .listen((items) {
          if (mounted) setState(() => _activity = items);
        }, onError: _setError);
    _tasksSubscription = _useCases.watchTasks(widget.project.id).listen((
      tasks,
    ) {
      if (mounted) {
        setState(
          () => _subtasks = tasks
              .where((task) => task.parentTaskId == _task.id)
              .toList(),
        );
      }
    }, onError: _setError);
  }

  void _setError(Object error, [StackTrace? stackTrace]) {
    if (mounted) setState(() => _error = error.toString());
  }

  @override
  void dispose() {
    _commentsSubscription?.cancel();
    _activitySubscription?.cancel();
    _tasksSubscription?.cancel();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.backgroundColor,
    appBar: AppBar(
      backgroundColor: AppColors.backgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Task details',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      actions: [
        if (widget.canManage)
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (action) {
              if (action == 'edit') _editTask();
              if (action == 'archive') _archive();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit task')),
              PopupMenuItem(value: 'archive', child: Text('Archive task')),
            ],
          ),
        const SizedBox(width: 6),
      ],
    ),
    body: _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
          )
        : Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                children: [
                  _TaskHero(task: _task, statusLabel: _statusLabel),
                  const SizedBox(height: 16),
                  _DetailSection(
                    title: 'Progress',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TaskLifecycle(
                          status: _task.status,
                          label: _statusLabel,
                        ),
                        if (_canChangeStatus) ...[
                          const SizedBox(height: 16),
                          DropdownButtonFormField<ProjectTaskStatus>(
                            initialValue: _task.status,
                            decoration: InputDecoration(
                              labelText: 'Update status',
                              filled: true,
                              fillColor: AppColors.backgroundColor,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: ProjectTaskStatus.values
                                .map(
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text(_statusLabel(value)),
                                  ),
                                )
                                .toList(),
                            onChanged: _submitting
                                ? null
                                : (value) {
                                    if (value != null) _changeStatus(value);
                                  },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Description',
                    child: Text(
                      _task.description.isEmpty
                          ? 'No description has been added yet.'
                          : _task.description,
                      style: TextStyle(
                        color: _task.description.isEmpty
                            ? AppColors.greyColor
                            : AppColors.blackColor,
                        height: 1.55,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Task properties',
                    child: Column(
                      children: [
                        _propertyRow(
                          Icons.person_outline_rounded,
                          'Assignee',
                          _memberLabel(_task.assigneeId),
                        ),
                        _propertyRow(
                          Icons.flag_outlined,
                          'Reporter',
                          _memberLabel(_task.reporterId),
                        ),
                        _propertyRow(
                          Icons.calendar_today_outlined,
                          'Due date',
                          _task.dueDate == null
                              ? 'No due date'
                              : '${_task.dueDate!.day}/${_task.dueDate!.month}/${_task.dueDate!.year}',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Subtasks',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_subtasks.where((task) => task.status == ProjectTaskStatus.done).length} of ${_subtasks.length} completed',
                                style: const TextStyle(
                                  color: AppColors.greyColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (widget.canManage)
                              TextButton.icon(
                                onPressed: _submitting ? null : _createSubtask,
                                icon: const Icon(Icons.add_rounded, size: 17),
                                label: const Text('Add'),
                              ),
                          ],
                        ),
                        if (_subtasks.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              minHeight: 6,
                              value: _subtasks.isEmpty
                                  ? 0
                                  : _subtasks
                                            .where(
                                              (task) =>
                                                  task.status ==
                                                  ProjectTaskStatus.done,
                                            )
                                            .length /
                                        _subtasks.length,
                              backgroundColor: AppColors.primaryColor
                                  .withValues(alpha: .08),
                              valueColor: AlwaysStoppedAnimation(
                                AppColors.greenColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ..._subtasks.map(
                            (task) => Container(
                              margin: const EdgeInsets.only(bottom: 7),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: CheckboxListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                value: task.status == ProjectTaskStatus.done,
                                onChanged: _submitting
                                    ? null
                                    : (checked) => _changeSubtaskStatus(
                                        task,
                                        checked == true,
                                      ),
                                activeColor: AppColors.greenColor,
                                title: Text(
                                  task.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  _memberLabel(task.assigneeId),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.greyColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ] else
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text(
                              'Break this task into smaller steps to track progress.',
                              style: TextStyle(
                                color: AppColors.greyColor,
                                height: 1.4,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Comments (${_comments.length})',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_comments.isEmpty)
                          const Text(
                            'Start the discussion for this task.',
                            style: TextStyle(color: AppColors.greyColor),
                          )
                        else
                          ..._comments.map(
                            (comment) => _CommentBubble(
                              author: _memberLabel(comment.authorId),
                              content: comment.content,
                              date: comment.createdAt,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsetsDirectional.only(start: 14),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.primaryColor.withValues(
                                alpha: .08,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _commentController,
                                  maxLines: 4,
                                  minLines: 1,
                                  decoration: const InputDecoration(
                                    hintText: 'Write a comment…',
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.send_rounded,
                                  color: AppColors.primaryColor,
                                ),
                                onPressed: _submitting ? null : _addComment,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Activity',
                    child: _activity.isEmpty
                        ? const Text(
                            'Updates will appear here as the task progresses.',
                            style: TextStyle(color: AppColors.greyColor),
                          )
                        : Column(
                            children: _activity
                                .map(
                                  (event) => _ActivityRow(
                                    title: _activityLabel(event.type),
                                    actor: _memberLabel(event.actorId),
                                    date: event.createdAt,
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                ],
              ),
              if (_submitting)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
  );
  Widget _propertyRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primaryColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.greyColor),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
  String _memberLabel(String? userId) {
    if (userId == null || userId.isEmpty) return 'Unassigned';
    for (final member in widget.members) {
      if (member.userId == userId) return member.displayName;
    }
    return 'Project member';
  }

  String _statusLabel(ProjectTaskStatus status) => status.name
      .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match.group(0)}')
      .replaceFirstMapped(
        RegExp(r'^.'),
        (match) => match.group(0)!.toUpperCase(),
      );
  String _activityLabel(String value) => value.replaceAll('_', ' ');
  Future<void> _changeStatus(ProjectTaskStatus status) async {
    setState(() => _submitting = true);
    try {
      await _useCases.updateStatus(
        projectId: widget.project.id,
        taskId: _task.id,
        status: status,
        actorId: _userId,
      );
      if (mounted) {
        setState(
          () => _task = ProjectTaskModel(
            id: _task.id,
            projectId: _task.projectId,
            title: _task.title,
            description: _task.description,
            type: _task.type,
            priority: _task.priority,
            status: status,
            reporterId: _task.reporterId,
            assigneeId: _task.assigneeId,
            createdAt: _task.createdAt,
            updatedAt: _task.updatedAt,
            dueDate: _task.dueDate,
            parentTaskId: _task.parentTaskId,
            archivedAt: _task.archivedAt,
          ),
        );
      }
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _addComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await _useCases.addComment(
        projectId: widget.project.id,
        taskId: _task.id,
        authorId: _userId,
        content: content,
      );
      _commentController.clear();
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _changeSubtaskStatus(
    ProjectTaskModel task,
    bool completed,
  ) async {
    setState(() => _submitting = true);
    try {
      await _useCases.updateStatus(
        projectId: widget.project.id,
        taskId: task.id,
        status: completed ? ProjectTaskStatus.done : ProjectTaskStatus.todo,
        actorId: _userId,
      );
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _createSubtask() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add subtask'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Subtask title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await _useCases.createTask(
        ProjectTaskModel(
          id: '',
          projectId: widget.project.id,
          title: title,
          description: '',
          type: ProjectTaskType.subtask,
          priority: _task.priority,
          status: ProjectTaskStatus.todo,
          reporterId: _userId,
          assigneeId: _task.assigneeId,
          createdAt: null,
          updatedAt: null,
          parentTaskId: _task.id,
        ),
      );
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editTask() async {
    final updated = await showModalBottomSheet<ProjectTaskModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditTaskSheet(
        project: widget.project,
        task: _task,
        members: widget.members,
      ),
    );
    if (updated == null) return;
    setState(() => _submitting = true);
    try {
      await _useCases.updateTask(task: updated, actorId: _userId);
      if (mounted) setState(() => _task = updated);
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _archive() async {
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive task?'),
        content: const Text('Comments and activity will be preserved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (shouldArchive != true) return;
    try {
      await _useCases.archiveTask(
        projectId: widget.project.id,
        taskId: _task.id,
        actorId: _userId,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _setError(error);
    }
  }
}

class _TaskLifecycle extends StatelessWidget {
  const _TaskLifecycle({required this.status, required this.label});
  final ProjectTaskStatus status;
  final String Function(ProjectTaskStatus) label;
  @override
  Widget build(BuildContext context) {
    final steps = [
      ProjectTaskStatus.todo,
      ProjectTaskStatus.inProgress,
      ProjectTaskStatus.inReview,
      ProjectTaskStatus.done,
    ];
    final current = status == ProjectTaskStatus.blocked
        ? 1
        : steps.indexOf(status);
    return Row(
      children: List.generate(steps.length, (index) {
        final active = index <= current;
        final color = active
            ? AppColors.primaryColor
            : AppColors.primaryColor.withValues(alpha: .12);
        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 25,
                    height: 25,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      index < current ? Icons.check_rounded : Icons.circle,
                      size: index < current ? 15 : 8,
                      color: active ? Colors.white : AppColors.greyColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 58,
                    child: Text(
                      ['To do', 'Active', 'Review', 'Done'][index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active
                            ? AppColors.primaryColor
                            : AppColors.greyColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (index != steps.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 20),
                    color: index < current
                        ? AppColors.primaryColor
                        : AppColors.primaryColor.withValues(alpha: .12),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _TaskHero extends StatelessWidget {
  const _TaskHero({required this.task, required this.statusLabel});
  final ProjectTaskModel task;
  final String Function(ProjectTaskStatus) statusLabel;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.primaryColor,
          AppColors.primaryColor.withValues(alpha: .88),
        ],
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryColor.withValues(alpha: .16),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _HeroBadge(text: statusLabel(task.status), color: Colors.white),
            const SizedBox(width: 7),
            _HeroBadge(text: task.priority.name, color: AppColors.orangeColor),
            const Spacer(),
            Icon(
              Icons.task_alt_rounded,
              color: Colors.white.withValues(alpha: .75),
              size: 24,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          task.title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              Icons.label_outline_rounded,
              size: 15,
              color: Colors.white.withValues(alpha: .8),
            ),
            const SizedBox(width: 6),
            Text(
              task.type.name,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .86),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.text, required this.color});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.primaryColor.withValues(alpha: .055)),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryColor.withValues(alpha: .025),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class _CommentBubble extends StatelessWidget {
  const _CommentBubble({
    required this.author,
    required this.content,
    this.date,
  });
  final String author;
  final String content;
  final DateTime? date;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.lightPurpleColor,
          child: const Icon(
            Icons.person_outline,
            size: 18,
            color: AppColors.primaryColor,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        author,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      _dateLabel(date),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.greyColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(content),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  String _dateLabel(DateTime? value) =>
      value == null ? 'Now' : '${value.day}/${value.month}';
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.title, required this.actor, this.date});
  final String title;
  final String actor;
  final DateTime? date;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 2, bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            const Icon(Icons.circle, size: 10, color: AppColors.purple500),
            Container(width: 1, height: 25, color: AppColors.lightPurpleColor),
          ],
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                '$actor${date == null ? '' : ' · ${date!.day}/${date!.month}'}',
                style: const TextStyle(
                  color: AppColors.greyColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EditTaskSheet extends StatefulWidget {
  const _EditTaskSheet({
    required this.project,
    required this.task,
    required this.members,
  });
  final ProjectWorkspaceModel project;
  final ProjectTaskModel task;
  final List<ProjectMemberProfile> members;
  @override
  State<_EditTaskSheet> createState() => _EditTaskSheetState();
}

class _EditTaskSheetState extends State<_EditTaskSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.task.title,
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.task.description,
  );
  late ProjectTaskType _type = widget.task.type;
  late ProjectTaskPriority _priority = widget.task.priority;
  late String? _assigneeId = widget.task.assigneeId;
  late DateTime? _dueDate = widget.task.dueDate;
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit task',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Update task details and ownership',
                        style: TextStyle(color: AppColors.greyColor),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'BASIC INFORMATION',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.greyColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: 'Task title',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _description,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'WORKFLOW',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.greyColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                DropdownButtonFormField<ProjectTaskType>(
                  initialValue: _type,
                  decoration: const InputDecoration(
                    labelText: 'Task type',
                    filled: true,
                    fillColor: Colors.white,
                  ),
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
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    filled: true,
                    fillColor: Colors.white,
                  ),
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
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _assigneeId,
                  decoration: const InputDecoration(
                    labelText: 'Assignee',
                    filled: true,
                    fillColor: Colors.white,
                  ),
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
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_today_outlined),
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
                    onPressed: _save,
                    child: const Text('Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (date != null && mounted) setState(() => _dueDate = date);
  }

  void _save() {
    if (_title.text.trim().isEmpty) return;
    Navigator.pop(
      context,
      ProjectTaskModel(
        id: widget.task.id,
        projectId: widget.task.projectId,
        title: _title.text.trim(),
        description: _description.text.trim(),
        type: _type,
        priority: _priority,
        status: widget.task.status,
        reporterId: widget.task.reporterId,
        assigneeId: _assigneeId,
        createdAt: widget.task.createdAt,
        updatedAt: widget.task.updatedAt,
        dueDate: _dueDate,
        parentTaskId: widget.task.parentTaskId,
        archivedAt: widget.task.archivedAt,
      ),
    );
  }
}
