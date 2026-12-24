import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_activity_item.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_overview_summary.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';

class RecentActivitySection extends StatelessWidget {
  final WorkspaceOverviewSummary summary;
  final ValueChanged<WorkspaceTaskModel> onTaskTap;

  const RecentActivitySection({
    super.key,
    required this.summary,
    required this.onTaskTap,
  });

  @override
  Widget build(BuildContext context) {
    final activities = summary.recentActivities;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OverviewSectionHeader(
          title: summary.isLeader ? 'Recent Activity' : 'Your Recent Activity',
        ),
        SizedBox(height: 10.h),
        if (activities.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 24.h),
            decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
            child: Column(
              children: [
                Container(
                  width: 46.w,
                  height: 46.w,
                  decoration: BoxDecoration(
                    color: context.appColors.selectedSurface,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    Icons.history_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 22.sp,
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  'No recent activity yet',
                  style: TextStyles.caption.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  summary.isLeader
                      ? 'Task updates and team milestones in this project will appear here.'
                      : 'Updates on tasks assigned to you will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.greyColor,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(vertical: 6.h),
              itemCount: activities.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                indent: 58.w,
                endIndent: 16.w,
                color: context.appColors.divider,
              ),
              itemBuilder: (context, index) {
                final item = activities[index];
                return _ActivityRow(
                  item: item,
                  onTap: item.task != null ? () => onTaskTap(item.task!) : null,
                );
              },
            ),
          ),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final WorkspaceActivityItem item;
  final VoidCallback? onTap;

  const _ActivityRow({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final visual = _visualForType(item.type);
    final metaParts = <String>[
      if (item.actorName != null && item.actorName!.trim().isNotEmpty)
        item.actorName!.trim(),
      WorkspaceOverviewStyle.formatRelativeTime(item.timestamp),
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34.w,
              height: 34.w,
              decoration: BoxDecoration(
                color: visual.softColor,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(visual.icon, color: visual.color, size: 17.sp),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.subjectTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    item.actionDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.greyColor,
                      fontSize: 11.5.sp,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    metaParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.blurcl,
                  size: 18.sp,
                ),
              ),
          ],
        ),
      ),
    );
  }

  _ActivityVisual _visualForType(WorkspaceActivityType type) {
    switch (type) {
      case WorkspaceActivityType.taskCreated:
        return const _ActivityVisual(
          icon: Icons.add_task_rounded,
          color: AppColors.primaryColor,
          softColor: AppColors.lightPurpleColor,
        );
      case WorkspaceActivityType.taskInProgress:
        return const _ActivityVisual(
          icon: Icons.timelapse_rounded,
          color: AppColors.purple500,
          softColor: AppColors.lightPurpleColor,
        );
      case WorkspaceActivityType.taskInReview:
        return const _ActivityVisual(
          icon: Icons.rate_review_outlined,
          color: AppColors.orangeColor,
          softColor: Color(0xFFFFF1E4),
        );
      case WorkspaceActivityType.taskBlocked:
        return const _ActivityVisual(
          icon: Icons.block_rounded,
          color: AppColors.redColor,
          softColor: AppColors.lighRedColor,
        );
      case WorkspaceActivityType.taskCompleted:
        return const _ActivityVisual(
          icon: Icons.check_circle_outline_rounded,
          color: AppColors.greenColor,
          softColor: AppColors.lightGreenColor,
        );
      case WorkspaceActivityType.taskArchived:
        return const _ActivityVisual(
          icon: Icons.archive_outlined,
          color: AppColors.greyColor,
          softColor: Color(0xFFF1F5F9),
        );
      case WorkspaceActivityType.memberJoined:
        return const _ActivityVisual(
          icon: Icons.person_add_alt_1_outlined,
          color: AppColors.primaryColor,
          softColor: AppColors.lightPurpleColor,
        );
      case WorkspaceActivityType.taskUpdated:
        return const _ActivityVisual(
          icon: Icons.edit_note_rounded,
          color: AppColors.purple500,
          softColor: AppColors.lightPurpleColor,
        );
    }
  }
}

class _ActivityVisual {
  final IconData icon;
  final Color color;
  final Color softColor;

  const _ActivityVisual({
    required this.icon,
    required this.color,
    required this.softColor,
  });
}
