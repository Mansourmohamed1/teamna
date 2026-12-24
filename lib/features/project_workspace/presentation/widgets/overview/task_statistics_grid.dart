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

class TaskStatisticsGrid extends StatelessWidget {
  final WorkspaceOverviewSummary summary;
  final ValueChanged<WorkspaceTaskStatus> onStatusTap;
  final VoidCallback onOpenBoard;

  const TaskStatisticsGrid({
    super.key,
    required this.summary,
    required this.onStatusTap,
    required this.onOpenBoard,
  });

  @override
  Widget build(BuildContext context) {
    final total = summary.totalActiveTasks;

    final items = [
      _TaskStatItem(status: WorkspaceTaskStatus.todo, count: summary.todoCount),
      _TaskStatItem(
        status: WorkspaceTaskStatus.inProgress,
        count: summary.inProgressCount,
      ),
      _TaskStatItem(
        status: WorkspaceTaskStatus.inReview,
        count: summary.inReviewCount,
      ),
      _TaskStatItem(
        status: WorkspaceTaskStatus.blocked,
        count: summary.blockedCount,
      ),
    ];

    final doneItem = _TaskStatItem(
      status: WorkspaceTaskStatus.done,
      count: summary.doneCount,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OverviewSectionHeader(
          title: summary.isLeader ? 'Task Statistics' : 'Your Task Statistics',
          actionLabel: 'Open Board',
          onActionTap: onOpenBoard,
        ),
        SizedBox(height: 10.h),
        if (total > 0) ...[
          _SegmentedTaskDistributionBar(summary: summary),
          SizedBox(height: 12.h),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = 10.w;
            final cardWidth = (constraints.maxWidth - spacing) / 2;
            return Column(
              children: [
                Wrap(
                  spacing: spacing,
                  runSpacing: 10.h,
                  children: items.map((item) {
                    return SizedBox(
                      width: cardWidth,
                      child: _StatCard(
                        item: item,
                        totalActiveTasks: total,
                        onTap: () => onStatusTap(item.status),
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 10.h),
                _DoneWideStatCard(
                  item: doneItem,
                  totalActiveTasks: total,
                  onTap: () => onStatusTap(doneItem.status),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TaskStatItem {
  final WorkspaceTaskStatus status;
  final int count;

  const _TaskStatItem({required this.status, required this.count});
}

class _SegmentedTaskDistributionBar extends StatelessWidget {
  final WorkspaceOverviewSummary summary;

  const _SegmentedTaskDistributionBar({required this.summary});

  @override
  Widget build(BuildContext context) {
    final segments = [
      (WorkspaceTaskStatus.done, summary.doneCount),
      (WorkspaceTaskStatus.inReview, summary.inReviewCount),
      (WorkspaceTaskStatus.inProgress, summary.inProgressCount),
      (WorkspaceTaskStatus.todo, summary.todoCount),
      (WorkspaceTaskStatus.blocked, summary.blockedCount),
    ].where((entry) => entry.$2 > 0).toList();

    if (segments.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
        child: SizedBox(
          height: 8.h,
          child: Row(
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                Expanded(
                  flex: segments[i].$2,
                  child: Container(
                    color: WorkspaceOverviewStyle.statusColor(
                      segments[i].$1,
                      context: context,
                    ),
                  ),
                ),
                if (i < segments.length - 1) SizedBox(width: 2.w),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final _TaskStatItem item;
  final int totalActiveTasks;
  final VoidCallback onTap;

  const _StatCard({
    required this.item,
    required this.totalActiveTasks,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = WorkspaceOverviewStyle.statusColor(
      item.status,
      context: context,
    );
    final softColor = WorkspaceOverviewStyle.statusSoftColor(
      item.status,
      context: context,
    );
    final icon = WorkspaceOverviewStyle.statusIcon(item.status);
    final ratio = totalActiveTasks > 0
        ? (item.count / totalActiveTasks).clamp(0.0, 1.0)
        : 0.0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: WorkspaceOverviewStyle.cardDecoration(
            context: context,
            borderColor:
                item.status == WorkspaceTaskStatus.blocked && item.count > 0
                ? AppColors.redColor.withValues(alpha: 0.3)
                : context.appColors.border,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(
                      color: softColor,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(icon, color: color, size: 18.sp),
                  ),
                  const Spacer(),
                  Text(
                    '${item.count}',
                    style: TextStyles.title2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 20.sp,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Text(
                item.status.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                ),
              ),
              SizedBox(height: 6.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 4.h,
                  backgroundColor: softColor,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoneWideStatCard extends StatelessWidget {
  final _TaskStatItem item;
  final int totalActiveTasks;
  final VoidCallback onTap;

  const _DoneWideStatCard({
    required this.item,
    required this.totalActiveTasks,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = WorkspaceOverviewStyle.statusColor(
      item.status,
      context: context,
    );
    final softColor = WorkspaceOverviewStyle.statusSoftColor(
      item.status,
      context: context,
    );
    final pct = totalActiveTasks > 0
        ? ((item.count / totalActiveTasks) * 100).round()
        : 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
          decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
          child: Row(
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  WorkspaceOverviewStyle.statusIcon(item.status),
                  color: color,
                  size: 19.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.status.label,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      totalActiveTasks > 0
                          ? '$pct% of active tasks completed'
                          : 'No active tasks completed yet',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${item.count}',
                style: TextStyles.title2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 20.sp,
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
