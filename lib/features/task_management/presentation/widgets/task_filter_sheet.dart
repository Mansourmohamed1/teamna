import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class TaskFilterSelection {
  const TaskFilterSelection({
    this.priority,
    this.type,
    this.assigneeId,
    this.dueDateFilter = TaskDueDateFilter.all,
  });

  final ProjectTaskPriority? priority;
  final ProjectTaskType? type;
  final String? assigneeId;
  final TaskDueDateFilter dueDateFilter;
}

class TaskFilterSheet extends StatefulWidget {
  const TaskFilterSheet({
    super.key,
    required this.members,
    this.priority,
    this.type,
    this.assigneeId,
    this.dueDateFilter = TaskDueDateFilter.all,
    this.showAssigneeFilter = true,
  });

  final List<ProjectMemberProfile> members;
  final ProjectTaskPriority? priority;
  final ProjectTaskType? type;
  final String? assigneeId;
  final TaskDueDateFilter dueDateFilter;
  final bool showAssigneeFilter;

  static Future<TaskFilterSelection?> show(
    BuildContext context, {
    required List<ProjectMemberProfile> members,
    ProjectTaskPriority? priority,
    ProjectTaskType? type,
    String? assigneeId,
    TaskDueDateFilter dueDateFilter = TaskDueDateFilter.all,
    bool showAssigneeFilter = true,
  }) {
    return showModalBottomSheet<TaskFilterSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFilterSheet(
        members: members,
        priority: priority,
        type: type,
        assigneeId: assigneeId,
        dueDateFilter: dueDateFilter,
        showAssigneeFilter: showAssigneeFilter,
      ),
    );
  }

  @override
  State<TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<TaskFilterSheet> {
  late ProjectTaskPriority? _priority = widget.priority;
  late ProjectTaskType? _type = widget.type;
  late String? _assigneeId = widget.assigneeId;
  late TaskDueDateFilter _dueDateFilter = widget.dueDateFilter;

  @override
  Widget build(BuildContext context) {
    final selectedAssignee = TaskVisuals.findMember(
      widget.members,
      _assigneeId,
    );

    return WorkspaceBottomSheet(
      title: 'Filter Tasks',
      subtitle: 'Refine tasks by priority, type, assignee, or schedule',
      footer: Row(
        children: [
          Expanded(
            child: WorkspaceSecondaryButton(
              label: 'Reset',
              compact: true,
              onPressed: () {
                setState(() {
                  _priority = null;
                  _type = null;
                  _assigneeId = null;
                  _dueDateFilter = TaskDueDateFilter.all;
                });
              },
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            flex: 2,
            child: WorkspacePrimaryButton(
              label: 'Apply Filters',
              compact: true,
              onPressed: () => Navigator.pop(
                context,
                TaskFilterSelection(
                  priority: _priority,
                  type: _type,
                  assigneeId: _assigneeId,
                  dueDateFilter: _dueDateFilter,
                ),
              ),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            children: [
              _FilterChipTile(
                label: 'Any',
                selected: _priority == null,
                onTap: () => setState(() => _priority = null),
              ),
              ...ProjectTaskPriority.values.map(
                (p) => _FilterChipTile(
                  label: TaskVisuals.priorityLabel(p),
                  color: TaskVisuals.priorityColor(p),
                  softColor: TaskVisuals.prioritySoftColor(p, context: context),
                  selected: _priority == p,
                  onTap: () => setState(() => _priority = p),
                ),
              ),
            ],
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
            children: [
              _FilterChipTile(
                label: 'Any',
                selected: _type == null,
                onTap: () => setState(() => _type = null),
              ),
              ...ProjectTaskType.values.map(
                (t) => _FilterChipTile(
                  label: TaskVisuals.typeLabel(t),
                  selected: _type == t,
                  onTap: () => setState(() => _type = t),
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          Text(
            'Schedule',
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
            children: TaskDueDateFilter.values
                .map(
                  (filter) => _FilterChipTile(
                    label: filter.label,
                    color: filter == TaskDueDateFilter.overdue
                        ? AppColors.redColor
                        : AppColors.primaryColor,
                    softColor: filter == TaskDueDateFilter.overdue
                        ? AppColors.lighRedColor
                        : context.appColors.selectedSurface,
                    selected: _dueDateFilter == filter,
                    onTap: () => setState(() => _dueDateFilter = filter),
                  ),
                )
                .toList(),
          ),
          if (widget.showAssigneeFilter && widget.members.isNotEmpty) ...[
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
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                _FilterChipTile(
                  label: 'Everyone',
                  selected: _assigneeId == null,
                  onTap: () => setState(() => _assigneeId = null),
                ),
                _FilterChipTile(
                  label: 'Unassigned',
                  selected: _assigneeId == '',
                  onTap: () => setState(() => _assigneeId = ''),
                ),
                ...widget.members.map(
                  (member) => _FilterChipTile(
                    label: member.displayName,
                    selected: selectedAssignee?.userId == member.userId,
                    onTap: () => setState(() => _assigneeId = member.userId),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipTile extends StatelessWidget {
  const _FilterChipTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.softColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  final Color? softColor;

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? context.appColors.selected;
    final activeSoft = softColor ?? context.appColors.selectedSurface;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: AnimatedContainer(
          duration: WorkspaceTokens.fastDuration,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: selected
                ? activeSoft
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selected
                  ? activeColor
                  : Theme.of(context).colorScheme.outline,
            ),
          ),
          child: Text(
            label,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: selected
                  ? activeColor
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
