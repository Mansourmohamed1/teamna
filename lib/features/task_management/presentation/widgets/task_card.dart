import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.allTasks,
    required this.members,
    required this.onTap,
  });

  final ProjectTaskModel task;
  final List<ProjectTaskModel> allTasks;
  final List<ProjectMemberProfile> members;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final assignee = TaskVisuals.findMember(members, task.assigneeId);
    final isOverdue = TaskVisuals.isTaskOverdue(task);
    final subtasks = allTasks
        .where((item) => item.parentTaskId == task.id)
        .toList();
    final completedSubtasks = subtasks
        .where((item) => item.status == ProjectTaskStatus.done)
        .length;

    final statusColor = TaskVisuals.statusColor(task.status);
    final priorityColor = TaskVisuals.priorityColor(task.priority);

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: WorkspaceSurface(
        onTap: onTap,
        padding: EdgeInsets.all(16.w),
        borderColor: task.status == ProjectTaskStatus.blocked
            ? AppColors.redColor.withValues(alpha: 0.25)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: [
                      WorkspaceStatusBadge(
                        label: TaskVisuals.statusLabel(task.status),
                        color: statusColor,
                        backgroundColor: TaskVisuals.statusSoftColor(
                          task.status,
                          context: context,
                        ),
                        icon: TaskVisuals.statusIcon(task.status),
                        compact: true,
                      ),
                      WorkspaceStatusBadge(
                        label: TaskVisuals.priorityLabel(task.priority),
                        color: priorityColor,
                        backgroundColor: TaskVisuals.prioritySoftColor(
                          task.priority,
                          context: context,
                        ),
                        icon: TaskVisuals.priorityIcon(task.priority),
                        compact: true,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 6.w),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18.sp,
                  color: AppColors.blurcl,
                ),
              ],
            ),
            SizedBox(height: 11.h),
            Text(
              task.title.trim().isEmpty ? 'Untitled task' : task.title.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WorkspaceTokens.cardTitleStyle(
                context: context,
                fontSize: 15.5.sp,
              ).copyWith(height: 1.3),
            ),
            if (task.description.trim().isNotEmpty) ...[
              SizedBox(height: 5.h),
              Text(
                task.description.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: semantic.textSecondary,
                  fontSize: 12.sp,
                ).copyWith(height: 1.4),
              ),
            ],
            if (subtasks.isNotEmpty) ...[
              SizedBox(height: 12.h),
              Row(
                children: [
                  Icon(
                    Icons.checklist_rounded,
                    size: 15.sp,
                    color: AppColors.primaryColor,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    '$completedSubtasks/${subtasks.length} subtasks',
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5.sp,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(completedSubtasks / subtasks.length * 100).round()}%',
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: completedSubtasks == subtasks.length
                          ? AppColors.greenColor
                          : AppColors.primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
                child: LinearProgressIndicator(
                  minHeight: 5.h,
                  value: completedSubtasks / subtasks.length,
                  backgroundColor: context.appColors.selectedSurface,
                  valueColor: const AlwaysStoppedAnimation(
                    AppColors.greenColor,
                  ),
                ),
              ),
            ],
            SizedBox(height: 12.h),
            Divider(height: 1, color: semantic.divider),
            SizedBox(height: 10.h),
            Row(
              children: [
                WorkspaceTagPill(
                  label: TaskVisuals.typeLabel(task.type),
                  icon: TaskVisuals.typeIcon(task.type),
                ),
                if (task.dueDate != null) ...[
                  SizedBox(width: 8.w),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 13.sp,
                          color: isOverdue
                              ? AppColors.redColor
                              : semantic.textSecondary,
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: Text(
                            WorkspaceTokens.formatDueLabel(task.dueDate!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WorkspaceTokens.captionStyle(
                              context: context,
                              color: isOverdue
                                  ? AppColors.redColor
                                  : semantic.textSecondary,
                              fontWeight: isOverdue
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 11.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(width: 8.w),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: assignee != null
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WorkspaceAvatar(
                                name: assignee.displayName,
                                initials: assignee.profile?.initials,
                                photoUrl: assignee.profile?.photoUrl,
                                size: 24.w,
                              ),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  assignee.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: WorkspaceTokens.captionStyle(
                                    context: context,
                                    color: semantic.textPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11.5.sp,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Text(
                            'Unassigned',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WorkspaceTokens.captionStyle(
                              context: context,
                              fontSize: 11.sp,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
