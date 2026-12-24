import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_overview_summary.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';

class AttentionRequiredCard extends StatelessWidget {
  final WorkspaceOverviewSummary summary;
  final ValueChanged<int> onOpenBoardFilter;
  final VoidCallback onOpenOverdue;
  final VoidCallback onOpenDueSoon;
  final ValueChanged<WorkspaceTaskModel> onOpenTaskDetail;

  const AttentionRequiredCard({
    super.key,
    required this.summary,
    required this.onOpenBoardFilter,
    required this.onOpenOverdue,
    required this.onOpenDueSoon,
    required this.onOpenTaskDetail,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final hasNextDueForDev =
        !summary.isLeader &&
        summary.nextDueTask != null &&
        !summary.hasAttentionItems;

    if (summary.totalActiveTasks == 0 && !summary.hasAttentionItems) {
      return const SizedBox.shrink();
    }

    if (!summary.hasAttentionItems && !hasNextDueForDev) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: isDark
              ? semantic.success.withValues(alpha: 0.12)
              : AppColors.lightGreenColor.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(AppSizes.radiusXl),
          border: Border.all(
            color: (isDark ? semantic.success : AppColors.greenColor)
                .withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34.w,
              height: 34.w,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.verified_outlined,
                color: isDark ? semantic.success : AppColors.greenColor,
                size: 19.sp,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'لا توجد مشكلات' : 'All clear',
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5.sp,
                    ),
                  ),
                  Text(
                    isArabic
                        ? (summary.isLeader
                              ? 'لا توجد مهام متأخرة أو متوقفة أو عاجلة.'
                              : 'لا توجد مهام مسندة متأخرة أو متوقفة.')
                        : (summary.isLeader
                              ? 'No overdue, blocked, or urgent tasks.'
                              : 'No overdue or blocked assigned tasks.'),
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (hasNextDueForDev) {
      final nextTask = summary.nextDueTask!;
      return Container(
        padding: EdgeInsets.all(16.w),
        decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Up Next',
              style: TextStyles.body.copyWith(
                fontFamily: AppFonts.Poppins,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 15.5.sp,
              ),
            ),
            SizedBox(height: 10.h),
            _AttentionRow(
              icon: Icons.event_note_rounded,
              color: AppColors.primaryColor,
              softColor: AppColors.lightPurpleColor,
              title: nextTask.title.isNotEmpty
                  ? nextTask.title
                  : 'Next due task',
              subtitle: nextTask.dueDate != null
                  ? WorkspaceOverviewStyle.formatDueLabel(nextTask.dueDate!)
                  : nextTask.status.label,
              countText: nextTask.status.label,
              onTap: () => onOpenTaskDetail(nextTask),
            ),
          ],
        ),
      );
    }

    final issueTotal =
        summary.overdueTasks.length +
        summary.blockedTasks.length +
        summary.dueSoonTasks.length;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: WorkspaceOverviewStyle.cardDecoration(
        context: context,
        borderColor:
            (summary.overdueTasks.isNotEmpty || summary.blockedTasks.isNotEmpty)
            ? AppColors.redColor.withValues(alpha: 0.25)
            : AppColors.orangeColor.withValues(alpha: 0.28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notification_important_outlined,
                color:
                    (summary.overdueTasks.isNotEmpty ||
                        summary.blockedTasks.isNotEmpty)
                    ? AppColors.redColor
                    : AppColors.orangeColor,
                size: 19.sp,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Attention Required',
                  style: TextStyles.body.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5.sp,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: AppColors.lighRedColor,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Text(
                  '$issueTotal',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.redColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          if (summary.overdueTasks.isNotEmpty) ...[
            _AttentionRow(
              icon: Icons.schedule_rounded,
              color: AppColors.redColor,
              softColor: AppColors.lighRedColor,
              title:
                  '${summary.overdueTasks.length} overdue '
                  '${summary.overdueTasks.length == 1 ? 'task' : 'tasks'}',
              subtitle: summary.overdueTasks.first.title.isNotEmpty
                  ? summary.overdueTasks.first.title
                  : 'Past scheduled due date',
              countText: '${summary.overdueTasks.length}',
              onTap: onOpenOverdue,
            ),
            if (summary.blockedTasks.isNotEmpty ||
                summary.dueSoonTasks.isNotEmpty)
              SizedBox(height: 8.h),
          ],
          if (summary.blockedTasks.isNotEmpty) ...[
            _AttentionRow(
              icon: Icons.block_rounded,
              color: AppColors.redColor,
              softColor: AppColors.lighRedColor,
              title:
                  '${summary.blockedTasks.length} blocked '
                  '${summary.blockedTasks.length == 1 ? 'task' : 'tasks'}',
              subtitle: summary.blockedTasks.first.blockerReason.isNotEmpty
                  ? summary.blockedTasks.first.blockerReason
                  : (summary.blockedTasks.first.title.isNotEmpty
                        ? summary.blockedTasks.first.title
                        : 'Requires resolution on Board'),
              countText: '${summary.blockedTasks.length}',
              onTap: () => onOpenBoardFilter(
                WorkspaceTaskStatus.blocked.boardFilterIndex,
              ),
            ),
            if (summary.dueSoonTasks.isNotEmpty) SizedBox(height: 8.h),
          ],
          if (summary.dueSoonTasks.isNotEmpty)
            _AttentionRow(
              icon: Icons.event_available_rounded,
              color: AppColors.orangeColor,
              softColor: const Color(0xFFFFF1E4),
              title:
                  '${summary.dueSoonTasks.length} '
                  '${summary.dueSoonTasks.length == 1 ? 'task' : 'tasks'} due soon',
              subtitle: summary.dueSoonTasks.first.title.isNotEmpty
                  ? '${summary.dueSoonTasks.first.title} · '
                        '${WorkspaceOverviewStyle.formatDueLabel(summary.dueSoonTasks.first.dueDate!)}'
                  : 'Due within the next 3 days',
              countText: '${summary.dueSoonTasks.length}',
              onTap: onOpenDueSoon,
            ),
        ],
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color softColor;
  final String title;
  final String subtitle;
  final String countText;
  final VoidCallback onTap;

  const _AttentionRow({
    required this.icon,
    required this.color,
    required this.softColor,
    required this.title,
    required this.subtitle,
    required this.countText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Material(
      color: semantic.elevatedSurface,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          child: Row(
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(icon, color: color, size: 18.sp),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.sp,
                      ),
                    ),
                    SizedBox(height: 1.h),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Text(
                  countText,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.sp,
                  ),
                ),
              ),
              SizedBox(width: 4.w),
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
  }
}
