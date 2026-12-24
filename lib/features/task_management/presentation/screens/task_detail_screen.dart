import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/task_status_policy.dart';
import 'package:t2mna/features/task_management/data/repositories/task_repository_impl.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_form_sheet.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_submission_section.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.project,
    required this.task,
    required this.canManage,
    this.canAssign = false,
    this.members = const [],
    this.currentUserId,
    this.useCases,
  });

  final ProjectWorkspaceModel project;
  final ProjectTaskModel task;
  final bool canManage;
  final bool canAssign;
  final List<ProjectMemberProfile> members;
  final String? currentUserId;
  final TaskUseCases? useCases;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late final TaskUseCases _useCases =
      widget.useCases ?? TaskUseCases(TaskRepositoryImpl());
  late ProjectTaskModel _task = widget.task;

  StreamSubscription<List<TaskCommentModel>>? _commentsSubscription;
  StreamSubscription<List<TaskActivityModel>>? _activitySubscription;
  StreamSubscription<List<ProjectTaskModel>>? _tasksSubscription;
  StreamSubscription<List<TaskSubmissionModel>>? _submissionsSubscription;

  final _commentController = TextEditingController();
  String? _pendingCommentRequestId;
  String? _pendingCommentDraft;
  List<TaskCommentModel> _comments = const [];
  List<TaskActivityModel> _activity = const [];
  List<ProjectTaskModel> _subtasks = const [];
  List<TaskSubmissionModel> _submissions = const [];
  String? _error;
  final _streamErrors = <String, String>{};
  bool _submitting = false;
  bool _modalOpen = false;

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  bool get _canChangeStatus => widget.canManage || _task.assigneeId == _userId;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    _commentsSubscription?.cancel();
    _activitySubscription?.cancel();
    _tasksSubscription?.cancel();
    _submissionsSubscription?.cancel();
    _commentsSubscription = _useCases
        .watchComments(widget.project.id, _task.id)
        .listen((items) {
          if (mounted) {
            setState(() {
              _comments = items;
              _streamErrors.remove('comments');
            });
          }
        }, onError: (Object error) => _setStreamError('comments', error));
    _activitySubscription = _useCases
        .watchActivity(widget.project.id, _task.id)
        .listen((items) {
          if (mounted) {
            setState(() {
              _activity = items;
              _streamErrors.remove('activity');
            });
          }
        }, onError: (Object error) => _setStreamError('activity', error));
    _submissionsSubscription = _useCases
        .watchSubmissions(widget.project.id, _task.id)
        .listen((items) {
          if (mounted) {
            setState(() {
              _submissions = items;
              _streamErrors.remove('submissions');
            });
          }
        }, onError: (Object error) => _setStreamError('submissions', error));
    _tasksSubscription = _useCases.watchTasks(widget.project.id).listen((
      tasks,
    ) {
      if (!mounted) return;
      final refreshed = tasks.where((t) => t.id == _task.id).toList();
      setState(() {
        _streamErrors.remove('tasks');
        if (refreshed.isNotEmpty) {
          _task = refreshed.first;
        }
        _subtasks = tasks
            .where((task) => task.parentTaskId == _task.id)
            .toList();
      });
    }, onError: (Object error) => _setStreamError('tasks', error));
  }

  void _setStreamError(String source, Object error) {
    if (mounted) setState(() => _streamErrors[source] = error.toString());
  }

  void _setError(Object error) {
    if (mounted) setState(() => _error = error.toString());
  }

  @override
  void dispose() {
    _commentsSubscription?.cancel();
    _activitySubscription?.cancel();
    _tasksSubscription?.cancel();
    _submissionsSubscription?.cancel();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assignee = TaskVisuals.findMember(widget.members, _task.assigneeId);
    final reporter = TaskVisuals.findMember(widget.members, _task.reporterId);
    final completedSubtasks = _subtasks
        .where((t) => t.status == ProjectTaskStatus.done)
        .length;

    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
          'Task Details',
          style: WorkspaceTokens.headingStyle(
            context: context,
            fontSize: 18.sp,
          ),
        ),
        actions: [
          if (widget.canManage)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
              onSelected: (action) {
                if (action == 'edit') _editTask();
                if (action == 'archive') _archive();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit task')),
                PopupMenuItem(value: 'archive', child: Text('Archive task')),
              ],
            ),
          SizedBox(width: 6.w),
        ],
      ),
      body: Column(
        children: [
          if (_streamErrors.isNotEmpty)
            MaterialBanner(
              content: const Text(
                'Some task information could not be refreshed.',
              ),
              actions: [
                TextButton(onPressed: _subscribe, child: const Text('Retry')),
              ],
            ),
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _error = null),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          if (_submitting) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppDesign.padding,
                8.h,
                AppDesign.padding,
                24.h,
              ),
              children: [
                _TaskIdentityHero(task: _task),
                SizedBox(height: 14.h),
                TaskSubmissionSection(
                  projectId: widget.project.id,
                  task: _task,
                  submissions: _submissions,
                  currentUserId: _userId,
                  canManage: widget.canManage,
                  useCases: _useCases,
                ),
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(title: 'Workflow Status'),
                      SizedBox(height: 14.h),
                      _TaskLifecycleStepper(status: _task.status),
                      if (_canChangeStatus &&
                          TaskStatusPolicy.availableStatuses(
                            canManage: widget.canManage,
                            currentStatus: _task.status,
                          ).isNotEmpty) ...[
                        SizedBox(height: 16.h),
                        Divider(height: 1, color: context.appColors.border),
                        SizedBox(height: 12.h),
                        Text(
                          'Change status',
                          style: WorkspaceTokens.captionStyle(
                            context: context,
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Wrap(
                          spacing: 7.w,
                          runSpacing: 7.h,
                          children:
                              TaskStatusPolicy.availableStatuses(
                                canManage: widget.canManage,
                                currentStatus: _task.status,
                              ).map((s) {
                                final active = _task.status == s;
                                final color = TaskVisuals.statusColor(s);
                                final soft = TaskVisuals.statusSoftColor(
                                  s,
                                  context: context,
                                );
                                return Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _submitting || active
                                        ? null
                                        : () => _changeStatus(s),
                                    borderRadius: BorderRadius.circular(11.r),
                                    child: AnimatedContainer(
                                      duration: WorkspaceTokens.fastDuration,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 11.w,
                                        vertical: 7.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? soft
                                            : WorkspaceTokens.softSurfaceTint,
                                        borderRadius: BorderRadius.circular(
                                          11.r,
                                        ),
                                        border: Border.all(
                                          color: active
                                              ? color
                                              : context.appColors.border,
                                          width: active ? 1.4 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            TaskVisuals.statusIcon(s),
                                            size: 14.sp,
                                            color: active
                                                ? color
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                          SizedBox(width: 5.w),
                                          Text(
                                            TaskVisuals.statusLabel(s),
                                            style: WorkspaceTokens.captionStyle(
                                              context: context,
                                              color: active
                                                  ? color
                                                  : AppColors.textColor,
                                              fontWeight: active
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              fontSize: 11.5.sp,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(title: 'Description'),
                      SizedBox(height: 10.h),
                      Text(
                        _task.description.trim().isEmpty
                            ? 'No description has been added yet.'
                            : _task.description.trim(),
                        style: WorkspaceTokens.bodyStyle(
                          context: context,
                          color: _task.description.trim().isEmpty
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : Theme.of(context).colorScheme.onSurface,
                          fontSize: 13.5.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(title: 'People & Schedule'),
                      SizedBox(height: 12.h),
                      _PeoplePropertyRow(
                        label: 'Assignee',
                        member: assignee,
                        fallbackName: _memberLabel(_task.assigneeId),
                        onTap: (widget.canManage || widget.canAssign)
                            ? _changeAssignee
                            : null,
                      ),
                      SizedBox(height: 10.h),
                      _PeoplePropertyRow(
                        label: 'Reporter',
                        member: reporter,
                        fallbackName: _memberLabel(_task.reporterId),
                      ),
                      SizedBox(height: 10.h),
                      Divider(height: 1, color: context.appColors.border),
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 16.sp,
                            color: TaskVisuals.isTaskOverdue(_task)
                                ? AppColors.redColor
                                : AppColors.primaryColor,
                          ),
                          SizedBox(width: 9.w),
                          Expanded(
                            child: Text(
                              'Due date',
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 12.5.sp,
                              ),
                            ),
                          ),
                          if (_task.dueDate == null)
                            Text(
                              'No due date',
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 12.5.sp,
                              ),
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  WorkspaceTokens.formatShortDate(
                                    _task.dueDate!,
                                  ),
                                  style: WorkspaceTokens.captionStyle(
                                    context: context,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5.sp,
                                  ),
                                ),
                                if (TaskVisuals.isTaskOverdue(_task)) ...[
                                  SizedBox(width: 6.w),
                                  const WorkspaceStatusBadge(
                                    label: 'Overdue',
                                    color: AppColors.redColor,
                                    backgroundColor: AppColors.lighRedColor,
                                    compact: true,
                                  ),
                                ],
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WorkspaceSectionHeader(
                        title: 'Subtasks',
                        subtitle: _subtasks.isEmpty
                            ? 'Break work into smaller deliverables'
                            : '$completedSubtasks of ${_subtasks.length} completed',
                        count: _subtasks.length,
                        actionLabel: widget.canManage ? 'Add' : null,
                        onActionTap: widget.canManage && !_submitting
                            ? _createSubtask
                            : null,
                      ),
                      if (_subtasks.isNotEmpty) ...[
                        SizedBox(height: 10.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            WorkspaceTokens.pillRadius,
                          ),
                          child: LinearProgressIndicator(
                            minHeight: 6.h,
                            value: completedSubtasks / _subtasks.length,
                            backgroundColor: context.appColors.selectedSurface,
                            valueColor: const AlwaysStoppedAnimation(
                              AppColors.greenColor,
                            ),
                          ),
                        ),
                        SizedBox(height: 12.h),
                        ..._subtasks.map((subtask) {
                          final done = subtask.status == ProjectTaskStatus.done;
                          final canUpdate =
                              widget.canManage || subtask.assigneeId == _userId;
                          final nextStatus =
                              canUpdate && subtask.archivedAt == null
                              ? TaskStatusPolicy.nextSubtaskStatus(
                                  canManage: widget.canManage,
                                  currentStatus: subtask.status,
                                )
                              : null;
                          final subAssignee = TaskVisuals.findMember(
                            widget.members,
                            subtask.assigneeId,
                          );
                          return Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: InkWell(
                              key: ValueKey('subtask_status_${subtask.id}'),
                              onTap: _submitting || nextStatus == null
                                  ? null
                                  : () => _changeSubtaskStatus(
                                      subtask,
                                      nextStatus,
                                    ),
                              borderRadius: BorderRadius.circular(13.r),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 10.h,
                                ),
                                decoration: BoxDecoration(
                                  color: WorkspaceTokens.softSurfaceTint,
                                  borderRadius: BorderRadius.circular(13.r),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      done
                                          ? Icons.check_circle_rounded
                                          : subtask.status ==
                                                ProjectTaskStatus.inProgress
                                          ? Icons.timelapse_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
                                      size: 20.sp,
                                      color: done
                                          ? AppColors.greenColor
                                          : subtask.status ==
                                                ProjectTaskStatus.inProgress
                                          ? AppColors.primaryColor
                                          : Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                    ),
                                    SizedBox(width: 10.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            subtask.title,
                                            style:
                                                WorkspaceTokens.cardTitleStyle(
                                                  context: context,
                                                  fontSize: 13.sp,
                                                  color: done
                                                      ? AppColors.greyColor
                                                      : AppColors.textColor,
                                                ).copyWith(
                                                  decoration: done
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : null,
                                                ),
                                          ),
                                          if (subAssignee != null)
                                            Text(
                                              subAssignee.displayName,
                                              style:
                                                  WorkspaceTokens.captionStyle(
                                                    context: context,
                                                    fontSize: 11.sp,
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ] else ...[
                        SizedBox(height: 8.h),
                        Text(
                          'No subtasks added yet.',
                          style: WorkspaceTokens.captionStyle(context: context),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WorkspaceSectionHeader(
                        title: 'Discussion',
                        count: _comments.length,
                      ),
                      SizedBox(height: 12.h),
                      if (_comments.isEmpty)
                        Text(
                          'No comments yet. Share updates or questions with the team below.',
                          style: WorkspaceTokens.captionStyle(context: context),
                        )
                      else
                        ..._comments.map((comment) {
                          final author = TaskVisuals.findMember(
                            widget.members,
                            comment.authorId,
                          );
                          return _CommentCard(
                            authorName:
                                author?.displayName ??
                                _memberLabel(comment.authorId),
                            authorInitials: author?.profile?.initials,
                            authorPhotoUrl: author?.profile?.photoUrl,
                            authorRole: author?.membership.role,
                            content: comment.content,
                            date: comment.createdAt,
                            isMine: comment.authorId == _userId,
                          );
                        }),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WorkspaceSectionHeader(
                        title: 'Activity Timeline',
                        count: _activity.length,
                      ),
                      SizedBox(height: 12.h),
                      if (_activity.isEmpty)
                        Text(
                          'Updates will appear here as the task progresses.',
                          style: WorkspaceTokens.captionStyle(context: context),
                        )
                      else
                        for (var i = 0; i < _activity.length; i++)
                          _buildActivityItem(
                            _activity[i],
                            isLast: i == _activity.length - 1,
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _CommentComposer(
            controller: _commentController,
            submitting: _submitting,
            onSend: _addComment,
          ),
        ],
      ),
      ),
    );
  }

  WorkspaceTimelineItem _buildActivityItem(
    TaskActivityModel event, {
    required bool isLast,
  }) {
    final actor = _memberLabel(event.actorId);
    final time = event.createdAt != null
        ? WorkspaceTokens.formatRelativeTime(event.createdAt!)
        : '';

    String title = WorkspaceTokens.formatLabel(event.type);
    String? subtitle;
    IconData icon = Icons.history_rounded;
    Color color = AppColors.primaryColor;

    switch (event.type) {
      case 'task_created':
        title = 'Task created';
        icon = Icons.add_task_rounded;
        break;
      case 'task_completed':
        title = 'Marked as Done';
        icon = Icons.check_circle_outline_rounded;
        color = AppColors.greenColor;
        break;
      case 'status_changed':
        final from = event.details['from']?.toString() ?? '';
        final to = event.details['to']?.toString() ?? '';
        title = 'Status updated';
        if (from.isNotEmpty && to.isNotEmpty) {
          subtitle =
              '${WorkspaceTokens.formatLabel(from)} → ${WorkspaceTokens.formatLabel(to)}';
        }
        icon = Icons.sync_alt_rounded;
        color = AppColors.orangeColor;
        break;
      case 'assignee_changed':
        final toId = event.details['to']?.toString();
        title = 'Assignee updated';
        subtitle = 'Assigned to ${_memberLabel(toId)}';
        icon = Icons.person_outline_rounded;
        break;
      case 'comment_added':
        title = 'Added a comment';
        icon = Icons.chat_bubble_outline_rounded;
        break;
      case 'task_updated':
        title = 'Task details updated';
        icon = Icons.edit_note_rounded;
        break;
      case 'task_archived':
        title = 'Task archived';
        icon = Icons.archive_outlined;
        color = AppColors.greyColor;
        break;
    }

    return WorkspaceTimelineItem(
      title: title,
      subtitle: subtitle,
      meta: [actor, if (time.isNotEmpty) time].join(' · '),
      icon: icon,
      color: color,
      isLast: isLast,
    );
  }

  String _memberLabel(String? userId) {
    if (userId == null || userId.isEmpty) return 'Unassigned';
    for (final member in widget.members) {
      if (member.userId == userId) return member.displayName;
    }
    return 'Project member';
  }

  Future<void> _changeStatus(ProjectTaskStatus status) async {
    if (_submitting || !mounted) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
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
            updatedAt: DateTime.now(),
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

  Future<void> _changeAssignee() async {
    if (_submitting || _modalOpen || !mounted) return;
    _modalOpen = true;
    String? result;
    try {
      result = await TaskAssigneePickerSheet.show(
        context,
        members: widget.members,
        selectedAssigneeId: _task.assigneeId,
        title: 'Reassign Task',
      );
    } finally {
      if (mounted) _modalOpen = false;
    }
    if (result == null || !mounted) return;
    final nextAssignee = result.isEmpty ? null : result;
    if (nextAssignee == _task.assigneeId) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _useCases.updateAssignee(
        projectId: widget.project.id,
        taskId: _task.id,
        actorId: _userId,
        assigneeId: nextAssignee,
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
            status: _task.status,
            reporterId: _task.reporterId,
            assigneeId: nextAssignee,
            createdAt: _task.createdAt,
            updatedAt: DateTime.now(),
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
    final draft = _commentController.text;
    final content = draft.trim();
    if (_submitting || content.isEmpty) return;
    final requestId = _pendingCommentDraft == content
        ? _pendingCommentRequestId ?? _newCommentRequestId()
        : _newCommentRequestId();
    _pendingCommentDraft = content;
    _pendingCommentRequestId = requestId;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _useCases.addComment(
        projectId: widget.project.id,
        taskId: _task.id,
        authorId: _userId,
        content: content,
        requestId: requestId,
      );
      if (mounted) {
        if (_commentController.text == draft) _commentController.clear();
        if (_pendingCommentRequestId == requestId) {
          _pendingCommentDraft = null;
          _pendingCommentRequestId = null;
        }
      }
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _newCommentRequestId() {
    final random = Random.secure();
    return List<int>.generate(
      24,
      (_) => random.nextInt(256),
    ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> _changeSubtaskStatus(
    ProjectTaskModel task,
    ProjectTaskStatus nextStatus,
  ) async {
    if (_submitting || !mounted) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _useCases.updateStatus(
        projectId: widget.project.id,
        taskId: task.id,
        status: nextStatus,
        actorId: _userId,
      );
    } catch (error) {
      _setError(error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _createSubtask() async {
    if (_submitting || _modalOpen || !mounted) return;
    _modalOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _SubtaskSheet(
          parentTitle: _task.title,
          onSubmit: (title) async {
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
          },
        ),
      );
    } finally {
      if (mounted) _modalOpen = false;
    }
  }

  Future<void> _editTask() async {
    if (_submitting || _modalOpen || !mounted) return;
    _modalOpen = true;
    String? saveFailure;
    try {
      await TaskFormSheet.showEdit(
        context,
        project: widget.project,
        userId: _userId,
        task: _task,
        members: widget.members,
        failureMessage: () => saveFailure,
        onSubmit: (updated) async {
          if (_submitting || !mounted) return false;
          setState(() {
            _submitting = true;
            _error = null;
          });
          try {
            await _useCases.updateTask(task: updated, actorId: _userId);
            if (mounted) setState(() => _task = updated);
            return true;
          } catch (error) {
            saveFailure = error.toString();
            return false;
          } finally {
            if (mounted) setState(() => _submitting = false);
          }
        },
      );
    } finally {
      if (mounted) _modalOpen = false;
    }
  }

  Future<void> _archive() async {
    if (_submitting || _modalOpen || !mounted) return;
    _modalOpen = true;
    try {
      final shouldArchive = await WorkspaceConfirmationDialog.show(
        context,
        title: 'Archive Task?',
        message: 'This task will be removed from the active board. Comments and activity history are preserved.',
        confirmLabel: 'Archive Task',
        isDestructive: true,
        icon: Icons.archive_outlined,
      );
      if (!mounted || !shouldArchive) return;

      setState(() {
        _submitting = true;
        _error = null;
      });
      try {
        await _useCases.archiveTask(
          projectId: widget.project.id,
          taskId: _task.id,
          actorId: _userId,
        );
        if (mounted) Navigator.pop(context);
      } catch (error) {
        _setError(error);
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
    } finally {
      if (mounted) _modalOpen = false;
    }
  }
}

class _SubtaskSheet extends StatefulWidget {
  const _SubtaskSheet({required this.parentTitle, required this.onSubmit});

  final String parentTitle;
  final Future<void> Function(String title) onSubmit;

  @override
  State<_SubtaskSheet> createState() => _SubtaskSheetState();
}

class _SubtaskSheetState extends State<_SubtaskSheet> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (_submitting) return;
    if (title.isEmpty) {
      setState(() => _error = 'Enter a subtask title.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(title);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not save the subtask. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: WorkspaceBottomSheet(
        canClose: !_submitting,
        title: 'Add Subtask',
        subtitle: 'Create a smaller step under "${widget.parentTitle}"',
        footer: Row(
          children: [
            Expanded(
              child: WorkspaceSecondaryButton(
                label: 'Cancel',
                compact: true,
                onPressed: _submitting ? null : () => Navigator.pop(context),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: WorkspacePrimaryButton(
                label: 'Add Subtask',
                compact: true,
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WorkspaceTextField(
              controller: _controller,
              label: 'Subtask title',
              hintText: 'e.g. Write validation unit tests',
            ),
            if (_error != null) ...[
              SizedBox(height: 8.h),
              Text(_error!, style: TextStyle(color: AppColors.redColor)),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskIdentityHero extends StatelessWidget {
  const _TaskIdentityHero({required this.task});

  final ProjectTaskModel task;

  @override
  Widget build(BuildContext context) {
    final isOverdue = TaskVisuals.isTaskOverdue(task);
    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7.w,
            runSpacing: 6.h,
            children: [
              WorkspaceStatusBadge(
                label: TaskVisuals.statusLabel(task.status),
                color: AppColors.whiteColor,
                backgroundColor: AppColors.whiteColor.withValues(alpha: 0.2),
                icon: TaskVisuals.statusIcon(task.status),
                compact: true,
              ),
              WorkspaceStatusBadge(
                label: TaskVisuals.priorityLabel(task.priority),
                color: AppColors.whiteColor,
                backgroundColor: task.priority == ProjectTaskPriority.urgent
                    ? AppColors.redColor
                    : AppColors.orangeColor,
                icon: TaskVisuals.priorityIcon(task.priority),
                compact: true,
              ),
              WorkspaceTagPill(
                label: TaskVisuals.typeLabel(task.type),
                icon: TaskVisuals.typeIcon(task.type),
                color: AppColors.whiteColor,
                backgroundColor: AppColors.whiteColor.withValues(alpha: 0.14),
              ),
              if (isOverdue)
                const WorkspaceStatusBadge(
                  label: 'Overdue',
                  color: AppColors.whiteColor,
                  backgroundColor: AppColors.redColor,
                  icon: Icons.warning_amber_rounded,
                  compact: true,
                ),
            ],
          ),
          SizedBox(height: 14.h),
          Text(
            task.title.trim().isEmpty ? 'Untitled task' : task.title.trim(),
            style: WorkspaceTokens.headingStyle(
              context: context,
              color: AppColors.whiteColor,
              fontSize: 19.sp,
            ).copyWith(height: 1.25),
          ),
          if (task.createdAt != null || task.updatedAt != null) ...[
            SizedBox(height: 10.h),
            Text(
              [
                if (task.createdAt != null)
                  'Created ${WorkspaceTokens.formatRelativeTime(task.createdAt!)}',
                if (task.updatedAt != null)
                  'Updated ${WorkspaceTokens.formatRelativeTime(task.updatedAt!)}',
              ].join(' · '),
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: AppColors.whiteColor.withValues(alpha: 0.78),
                fontSize: 11.sp,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TaskLifecycleStepper extends StatelessWidget {
  const _TaskLifecycleStepper({required this.status});

  final ProjectTaskStatus status;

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
        final isBlockedHere =
            status == ProjectTaskStatus.blocked && index == current;
        final color = isBlockedHere
            ? AppColors.redColor
            : (active
                  ? AppColors.primaryColor
                  : AppColors.primaryColor.withValues(alpha: 0.14));

        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 26.w,
                    height: 26.w,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isBlockedHere
                          ? Icons.block_rounded
                          : (index < current
                                ? Icons.check_rounded
                                : Icons.circle),
                      size: isBlockedHere || index < current ? 14.sp : 8.sp,
                      color: active
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: 5.h),
                  SizedBox(
                    width: 58.w,
                    child: Text(
                      isBlockedHere
                          ? 'Blocked'
                          : const ['To Do', 'Active', 'Review', 'Done'][index],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: isBlockedHere
                            ? AppColors.redColor
                            : (active
                                  ? AppColors.primaryColor
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant),
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 10.sp,
                      ),
                    ),
                  ),
                ],
              ),
              if (index != steps.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: EdgeInsets.only(bottom: 18.h),
                    color: index < current
                        ? AppColors.primaryColor
                        : AppColors.primaryColor.withValues(alpha: 0.14),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _PeoplePropertyRow extends StatelessWidget {
  const _PeoplePropertyRow({
    required this.label,
    required this.member,
    required this.fallbackName,
    this.onTap,
  });

  final String label;
  final ProjectMemberProfile? member;
  final String fallbackName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final name = member?.displayName ?? fallbackName;
    final row = Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: WorkspaceTokens.captionStyle(
              context: context,
              fontSize: 12.5.sp,
            ),
          ),
        ),
        if (member != null) ...[
          WorkspaceAvatar(
            name: name,
            initials: member!.profile?.initials,
            photoUrl: member!.profile?.photoUrl,
            size: 26.w,
          ),
          SizedBox(width: 8.w),
        ],
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12.5.sp,
            ),
          ),
        ),
        if (onTap != null) ...[
          SizedBox(width: 6.w),
          Icon(Icons.edit_outlined, size: 14.sp, color: AppColors.primaryColor),
        ],
      ],
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: row,
      ),
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.authorName,
    required this.content,
    this.authorInitials,
    this.authorPhotoUrl,
    this.authorRole,
    this.date,
    this.isMine = false,
  });

  final String authorName;
  final String? authorInitials;
  final String? authorPhotoUrl;
  final String? authorRole;
  final String content;
  final DateTime? date;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceAvatar(
            name: authorName,
            initials: authorInitials,
            photoUrl: authorPhotoUrl,
            size: 34.w,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: isMine
                    ? context.appColors.selectedSurface
                    : context.appColors.elevatedSurface,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.primaryColor.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.cardTitleStyle(
                            context: context,
                            fontSize: 13.sp,
                          ),
                        ),
                      ),
                      Text(
                        date == null
                            ? 'Now'
                            : WorkspaceTokens.formatRelativeTime(date!),
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          fontSize: 10.5.sp,
                        ),
                      ),
                    ],
                  ),
                  if (authorRole != null && authorRole!.trim().isNotEmpty) ...[
                    Text(
                      WorkspaceTokens.formatLabel(authorRole!),
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.primaryColor,
                        fontSize: 10.5.sp,
                      ),
                    ),
                  ],
                  SizedBox(height: 5.h),
                  Text(
                    content,
                    style: WorkspaceTokens.bodyStyle(
                      context: context,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentComposer extends StatelessWidget {
  const _CommentComposer({
    required this.controller,
    required this.submitting,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool submitting;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          10.h,
          AppDesign.padding,
          12.h,
        ),
        decoration: BoxDecoration(
          color: semantic.surface,
          border: Border(top: BorderSide(color: semantic.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: context.appColors.elevatedSurface,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: context.appColors.border),
                ),
                child: TextField(
                  controller: controller,
                  maxLines: 4,
                  minLines: 1,
                  style: WorkspaceTokens.bodyStyle(
                    context: context,
                    fontSize: 13.5.sp,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Write a comment…',
                    hintStyle: WorkspaceTokens.captionStyle(
                      context: context,
                      color: AppColors.blurcl,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Material(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(13.r),
              child: InkWell(
                onTap: submitting ? null : onSend,
                borderRadius: BorderRadius.circular(13.r),
                child: SizedBox(
                  width: 44.w,
                  height: 44.w,
                  child: Icon(
                    Icons.send_rounded,
                    size: 19.sp,
                    color: AppColors.whiteColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
