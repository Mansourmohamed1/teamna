import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';

class WorkspaceTaskDetailSheet extends StatelessWidget {
  final WorkspaceTaskModel task;
  final String? assigneeDisplayName;
  final ValueChanged<int> onOpenBoardFilter;

  const WorkspaceTaskDetailSheet({
    super.key,
    required this.task,
    this.assigneeDisplayName,
    required this.onOpenBoardFilter,
  });

  static Future<void> show(
    BuildContext context, {
    required WorkspaceTaskModel task,
    String? assigneeDisplayName,
    required ValueChanged<int> onOpenBoardFilter,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.elevatedSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXxl),
        ),
      ),
      builder: (_) => WorkspaceTaskDetailSheet(
        task: task,
        assigneeDisplayName: assigneeDisplayName,
        onOpenBoardFilter: onOpenBoardFilter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = WorkspaceOverviewStyle.statusColor(
      task.status,
      context: context,
    );
    final statusSoftColor = WorkspaceOverviewStyle.statusSoftColor(
      task.status,
      context: context,
    );
    final resolvedAssignee =
        assigneeDisplayName ??
        (task.assigneeName.isNotEmpty ? task.assigneeName : null);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.blurcl.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: statusSoftColor,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        WorkspaceOverviewStyle.statusIcon(task.status),
                        size: 14.sp,
                        color: statusColor,
                      ),
                      SizedBox(width: 5.w),
                      Text(
                        task.isArchived ? 'Archived' : task.status.label,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (task.category.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightPurpleColor,
                      borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    ),
                    child: Text(
                      task.category,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              task.title.isNotEmpty ? task.title : 'Untitled task',
              style: TextStyles.title2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 18.sp,
              ),
            ),
            if (task.description.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                task.description,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13.sp,
                  height: 1.5,
                ),
              ),
            ],
            if (task.status == WorkspaceTaskStatus.blocked &&
                task.blockerReason.isNotEmpty) ...[
              SizedBox(height: 12.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: AppColors.lighRedColor.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18.sp,
                      color: AppColors.redColor,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        task.blockerReason,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 14.h),
            if (resolvedAssignee != null)
              _DetailMetaRow(
                icon: Icons.person_outline_rounded,
                label: 'Assignee',
                value: resolvedAssignee,
              ),
            if (task.dueDate != null) ...[
              SizedBox(height: 8.h),
              _DetailMetaRow(
                icon: Icons.event_outlined,
                label: 'Due date',
                value:
                    '${WorkspaceOverviewStyle.formatShortDate(task.dueDate!)} · '
                    '${WorkspaceOverviewStyle.formatDueLabel(task.dueDate!)}',
              ),
            ],
            if (task.latestActivityTime != null) ...[
              SizedBox(height: 8.h),
              _DetailMetaRow(
                icon: Icons.update_rounded,
                label: 'Last updated',
                value: WorkspaceOverviewStyle.formatRelativeTime(
                  task.latestActivityTime!,
                ),
              ),
            ],
            SizedBox(height: 18.h),
            AppButton(
              text: 'Open in Board',
              height: 46.h,
              onPressed: () {
                Navigator.pop(context);
                onOpenBoardFilter(task.status.boardFilterIndex);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class WorkspaceTaskListSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<WorkspaceTaskModel> tasks;
  final Color accentColor;
  final Map<String, String> memberNames;
  final ValueChanged<int> onOpenBoardFilter;

  const WorkspaceTaskListSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tasks,
    required this.accentColor,
    required this.memberNames,
    required this.onOpenBoardFilter,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<WorkspaceTaskModel> tasks,
    required Color accentColor,
    required Map<String, String> memberNames,
    required ValueChanged<int> onOpenBoardFilter,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.elevatedSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXxl),
        ),
      ),
      builder: (_) => WorkspaceTaskListSheet(
        title: title,
        subtitle: subtitle,
        tasks: tasks,
        accentColor: accentColor,
        memberNames: memberNames,
        onOpenBoardFilter: onOpenBoardFilter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.65;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.blurcl.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                title,
                style: TextStyles.title2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 14.h),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => SizedBox(height: 8.h),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    final statusColor = WorkspaceOverviewStyle.statusColor(
                      task.status,
                      context: context,
                    );
                    return Material(
                      color: context.appColors.surface,
                      borderRadius: BorderRadius.circular(14.r),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14.r),
                        onTap: () {
                          Navigator.pop(context);
                          WorkspaceTaskDetailSheet.show(
                            context,
                            task: task,
                            assigneeDisplayName: memberNames[task.assigneeId],
                            onOpenBoardFilter: onOpenBoardFilter,
                          );
                        },
                        child: Padding(
                          padding: EdgeInsets.all(12.w),
                          child: Row(
                            children: [
                              Container(
                                width: 8.w,
                                height: 34.h,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radiusRound,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task.title.isNotEmpty
                                          ? task.title
                                          : 'Untitled task',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyles.caption.copyWith(
                                        fontFamily: AppFonts.Poppins,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.sp,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      [
                                        task.status.label,
                                        if (task.dueDate != null)
                                          WorkspaceOverviewStyle.formatDueLabel(
                                            task.dueDate!,
                                          ),
                                      ].join(' · '),
                                      style: TextStyles.caption2.copyWith(
                                        fontFamily: AppFonts.Poppins,
                                        color: statusColor,
                                        fontSize: 11.sp,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.blurcl,
                                size: 18.sp,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 14.h),
              AppButton(
                text: 'Go to Board',
                height: 46.h,
                onPressed: () {
                  Navigator.pop(context);
                  final filter = tasks.isNotEmpty
                      ? tasks.first.status.boardFilterIndex
                      : 0;
                  onOpenBoardFilter(filter);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailMetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailMetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16.sp,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        SizedBox(width: 8.w),
        Text(
          label,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12.sp,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
        ),
      ],
    );
  }
}
