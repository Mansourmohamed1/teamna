import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/utils/task_picker_date.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({
    super.key,
    required this.project,
    required this.userId,
    required this.members,
    required this.onSubmit,
    this.existingTask,
    this.canAssignOthers = true,
    this.failureMessage,
  });

  final ProjectWorkspaceModel project;
  final String userId;
  final List<ProjectMemberProfile> members;
  final Future<bool> Function(ProjectTaskModel task) onSubmit;
  final ProjectTaskModel? existingTask;
  final bool canAssignOthers;
  final String? Function()? failureMessage;

  static Future<void> showCreate(
    BuildContext context, {
    required ProjectWorkspaceModel project,
    required String userId,
    required List<ProjectMemberProfile> members,
    required Future<bool> Function(ProjectTaskModel task) onSubmit,
    bool canAssignOthers = true,
    String? Function()? failureMessage,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFormSheet(
        project: project,
        userId: userId,
        members: members,
        onSubmit: onSubmit,
        canAssignOthers: canAssignOthers,
        failureMessage: failureMessage,
      ),
    );
  }

  static Future<void> showEdit(
    BuildContext context, {
    required ProjectWorkspaceModel project,
    required String userId,
    required ProjectTaskModel task,
    required List<ProjectMemberProfile> members,
    required Future<bool> Function(ProjectTaskModel task) onSubmit,
    bool canAssignOthers = true,
    String? Function()? failureMessage,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFormSheet(
        project: project,
        userId: userId,
        members: members,
        existingTask: task,
        onSubmit: onSubmit,
        canAssignOthers: canAssignOthers,
        failureMessage: failureMessage,
      ),
    );
  }

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  late final String _createTaskId = _newCreateTaskId();
  late final TextEditingController _title = TextEditingController(
    text: widget.existingTask?.title ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.existingTask?.description ?? '',
  );
  late ProjectTaskType _type =
      widget.existingTask?.type ?? ProjectTaskType.task;
  late ProjectTaskPriority _priority =
      widget.existingTask?.priority ?? ProjectTaskPriority.medium;
  late String? _assigneeId = widget.existingTask?.assigneeId;
  late DateTime? _dueDate = widget.existingTask?.dueDate;
  bool _submitting = false;
  String? _validationError;

  bool get _isEditing => widget.existingTask != null;

  String _newCreateTaskId() {
    final random = Random.secure();
    final suffix = random
        .nextInt(0x100000000)
        .toRadixString(16)
        .padLeft(8, '0');
    return 'task_${DateTime.now().microsecondsSinceEpoch}_$suffix';
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedMember = TaskVisuals.findMember(widget.members, _assigneeId);

    return PopScope(
      canPop: !_submitting,
      child: WorkspaceBottomSheet(
        canClose: !_submitting,
        title: _isEditing ? 'Edit Task' : 'Create Task',
        subtitle: _isEditing
            ? 'Update task details, ownership, and timeline'
            : 'Plan and assign the next deliverable for ${widget.project.projectName}',
        footer: Row(
          children: [
            Expanded(
              child: WorkspaceSecondaryButton(
                label: 'Cancel',
                compact: true,
                onPressed: _submitting ? null : () => Navigator.pop(context),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              flex: 2,
              child: WorkspacePrimaryButton(
                label: _isEditing ? 'Save Changes' : 'Create Task',
                icon: _isEditing ? Icons.check_rounded : Icons.add_rounded,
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
            if (_validationError != null) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(11.w),
                decoration: BoxDecoration(
                  color: AppColors.lighRedColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  _validationError!,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: AppColors.redColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
            ],
            WorkspaceTextField(
              controller: _title,
              label: 'Task title',
              hintText: 'e.g. Implement user profile verification flow',
            ),
            SizedBox(height: 14.h),
            WorkspaceTextField(
              controller: _description,
              label: 'Description',
              hintText: 'Acceptance criteria, links, or technical notes',
              maxLines: 4,
              minLines: 3,
            ),
            SizedBox(height: 18.h),
            Text(
              'Task Type',
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: ProjectTaskType.values.map((type) {
                final selected = _type == type;
                return _SelectorChip(
                  label: TaskVisuals.typeLabel(type),
                  icon: TaskVisuals.typeIcon(type),
                  color: context.appColors.selected,
                  softColor: context.appColors.selectedSurface,
                  selected: selected,
                  onTap: () => setState(() => _type = type),
                );
              }).toList(),
            ),
            SizedBox(height: 18.h),
            Text(
              'Priority',
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: ProjectTaskPriority.values.map((priority) {
                final selected = _priority == priority;
                return _SelectorChip(
                  label: TaskVisuals.priorityLabel(priority),
                  icon: TaskVisuals.priorityIcon(priority),
                  color: TaskVisuals.priorityColor(priority),
                  softColor: TaskVisuals.prioritySoftColor(
                    priority,
                    context: context,
                  ),
                  selected: selected,
                  onTap: () => setState(() => _priority = priority),
                );
              }).toList(),
            ),
            SizedBox(height: 18.h),
            Text(
              'Assignee',
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
            SizedBox(height: 8.h),
            WorkspaceSurface(
              onTap: _pickAssignee,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              elevated: false,
              child: Row(
                children: [
                  if (selectedMember != null)
                    WorkspaceAvatar(
                      name: selectedMember.displayName,
                      initials: selectedMember.profile?.initials,
                      photoUrl: selectedMember.profile?.photoUrl,
                      size: 34.w,
                    )
                  else
                    Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: const BoxDecoration(
                        color: WorkspaceTokens.softSlate,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_add_alt_1_outlined,
                        size: 16.sp,
                        color: WorkspaceTokens.slateText,
                      ),
                    ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedMember?.displayName ?? 'Unassigned',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.cardTitleStyle(
                            context: context,
                            fontSize: 13.5.sp,
                          ),
                        ),
                        Text(
                          selectedMember == null
                              ? 'Tap to assign a team member'
                              : (selectedMember.subtitle.isEmpty
                                    ? 'Assigned member'
                                    : selectedMember.subtitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.captionStyle(
                            context: context,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 19.sp,
                    color: context.appColors.mutedText,
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),
            Row(
              children: [
                Text(
                  'Due Date',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.sp,
                  ),
                ),
                const Spacer(),
                if (_dueDate != null)
                  GestureDetector(
                    onTap: () => setState(() => _dueDate = null),
                    child: Text(
                      'Clear date',
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.redColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                _QuickDateChip(
                  label: 'Today',
                  selected: _isSameDay(_dueDate, DateTime.now()),
                  onTap: () => setState(() {
                    final now = DateTime.now();
                    _dueDate = DateTime(now.year, now.month, now.day);
                  }),
                ),
                _QuickDateChip(
                  label: 'Tomorrow',
                  selected: _isSameDay(
                    _dueDate,
                    DateUtils.addDaysToDate(
                      DateUtils.dateOnly(DateTime.now()),
                      1,
                    ),
                  ),
                  onTap: () => setState(() {
                    _dueDate = DateUtils.addDaysToDate(
                      DateUtils.dateOnly(DateTime.now()),
                      1,
                    );
                  }),
                ),
                _QuickDateChip(
                  label: '+3 Days',
                  selected: _isSameDay(
                    _dueDate,
                    DateUtils.addDaysToDate(
                      DateUtils.dateOnly(DateTime.now()),
                      3,
                    ),
                  ),
                  onTap: () => setState(() {
                    _dueDate = DateUtils.addDaysToDate(
                      DateUtils.dateOnly(DateTime.now()),
                      3,
                    );
                  }),
                ),
                _SelectorChip(
                  label: _dueDate == null
                      ? 'Pick date'
                      : WorkspaceTokens.formatShortDate(_dueDate!),
                  icon: Icons.calendar_today_outlined,
                  color: context.appColors.selected,
                  softColor: context.appColors.selectedSurface,
                  selected: _dueDate != null,
                  onTap: _pickDueDate,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _isSameDay(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _pickAssignee() async {
    final assignableMembers = widget.canAssignOthers
        ? widget.members
        : widget.members.where((m) => m.userId == widget.userId).toList();
    final result = await TaskAssigneePickerSheet.show(
      context,
      members: assignableMembers,
      selectedAssigneeId: _assigneeId,
    );
    if (result == null || !mounted) return;
    setState(() {
      _assigneeId = result.isEmpty ? null : result;
    });
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final first = _isEditing ? DateTime(2020) : DateUtils.dateOnly(now);
    final last = DateTime(now.year + 5);
    final selected = await showDatePicker(
      context: context,
      initialDate: taskPickerInitialDate(
        _dueDate ?? now,
        firstDate: first,
        lastDate: last,
      ),
      firstDate: first,
      lastDate: last,
    );
    if (selected != null && mounted) {
      setState(() => _dueDate = selected);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _validationError = 'Please add a task title to continue.');
      return;
    }
    setState(() {
      _validationError = null;
      _submitting = true;
    });

    final base = widget.existingTask;
    final task = ProjectTaskModel(
      id: base?.id ?? _createTaskId,
      projectId: widget.project.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      type: _type,
      priority: _priority,
      status: base?.status ?? ProjectTaskStatus.todo,
      reporterId: base?.reporterId ?? widget.userId,
      assigneeId: _assigneeId,
      dueDate: _dueDate,
      createdAt: base?.createdAt,
      updatedAt: base?.updatedAt,
      parentTaskId: base?.parentTaskId,
      archivedAt: base?.archivedAt,
    );

    try {
      final ok = await widget.onSubmit(task);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        if (!ok) {
          _validationError =
              widget.failureMessage?.call() ??
              'Could not save the task. Please try again.';
        }
      });
      if (ok) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _validationError = 'Could not save the task. Please try again.';
      });
    }
  }
}

class _SelectorChip extends StatelessWidget {
  const _SelectorChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.softColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color softColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: AnimatedContainer(
          duration: WorkspaceTokens.fastDuration,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: selected ? softColor : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selected ? color : Theme.of(context).colorScheme.outline,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15.sp,
                color: selected
                    ? color
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              SizedBox(width: 6.w),
              Text(
                label,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: selected
                      ? color
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickDateChip extends StatelessWidget {
  const _QuickDateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: AnimatedContainer(
          duration: WorkspaceTokens.fastDuration,
          padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: selected
                ? context.appColors.selectedSurface
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
            ),
          ),
          child: Text(
            label,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12.sp,
            ),
          ),
        ),
      ),
    );
  }
}
