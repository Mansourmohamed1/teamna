import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeRecentActivitySection extends StatelessWidget {
  const HomeRecentActivitySection({
    super.key,
    required this.activities,
    required this.activityLimit,
    required this.onShowMore,
    required this.onEventTap,
  });

  final List<HomeActivityEvent> activities;
  final int activityLimit;
  final VoidCallback onShowMore;
  final ValueChanged<HomeActivityEvent> onEventTap;

  @override
  Widget build(BuildContext context) {
    final visible = activities.take(activityLimit).toList();
    final hasMore = activities.length > visible.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          eyebrow: 'Timeline',
          title: 'Recent Activity',
          subtitle: 'Verifiable updates from your applications and tasks',
        ),
        SizedBox(height: 12.h),
        if (visible.isEmpty)
          const WorkspaceEmptyState(
            icon: Icons.history_rounded,
            title: 'No recent activity yet',
            subtitle: 'Submissions, status decisions, task milestones, and handoffs will appear here chronologically.',
          )
        else
          HomeGlassSurface(
            elevated: false,
            radius: 20.r,
            padding: EdgeInsets.all(15.w),
            child: Column(
              children: [
                for (var i = 0; i < visible.length; i++)
                  _ActivityRow(
                    event: visible[i],
                    isLast: i == visible.length - 1,
                    onTap: () => onEventTap(visible[i]),
                  ),
                if (hasMore) ...[
                  SizedBox(height: 6.h),
                  TextButton(
                    onPressed: onShowMore,
                    child: Text(
                      'Show more activity (${activities.length - visible.length} more)',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.event,
    required this.isLast,
    required this.onTap,
  });

  final HomeActivityEvent event;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(event.type);
    final metaParts = <String>[
      if (event.actorName != null && event.actorName!.trim().isNotEmpty)
        event.actorName!.trim(),
      if (event.projectName.trim().isNotEmpty) event.projectName.trim(),
      WorkspaceTokens.formatRelativeTime(event.timestamp),
    ];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 30.w,
                  height: 30.w,
                  decoration: BoxDecoration(
                    color: style.bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, size: 15.sp, color: style.fg),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: EdgeInsets.symmetric(vertical: 4.h),
                      color: AppColors.bordercl,
                    ),
                  ),
              ],
            ),
            SizedBox(width: 11.w),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 2.h : 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.bodyStyle(
                        context: context,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 12.5.sp,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      metaParts.join(' · '),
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
            ),
          ],
        ),
      ),
    );
  }

  static ({Color fg, Color bg, IconData icon}) _styleFor(
    HomeActivityType type,
  ) {
    switch (type) {
      case HomeActivityType.applicationSubmitted:
        return (
          fg: AppColors.primaryColor,
          bg: AppColors.lightPurpleColor,
          icon: Icons.send_rounded,
        );
      case HomeActivityType.applicationAccepted:
        return (
          fg: HomeDesignTokens.greenText,
          bg: HomeDesignTokens.greenBg,
          icon: Icons.check_circle_rounded,
        );
      case HomeActivityType.applicationRejected:
        return (
          fg: HomeDesignTokens.redText,
          bg: HomeDesignTokens.redBg,
          icon: Icons.cancel_rounded,
        );
      case HomeActivityType.applicationUpdated:
        return (
          fg: HomeDesignTokens.amberText,
          bg: HomeDesignTokens.amberBg,
          icon: Icons.info_outline_rounded,
        );
      case HomeActivityType.taskCompleted:
        return (
          fg: HomeDesignTokens.greenText,
          bg: HomeDesignTokens.greenBg,
          icon: Icons.task_alt_rounded,
        );
      case HomeActivityType.taskBlocked:
        return (
          fg: HomeDesignTokens.redText,
          bg: HomeDesignTokens.redBg,
          icon: Icons.block_rounded,
        );
      case HomeActivityType.taskInReview:
        return (
          fg: AppColors.orangeColor,
          bg: WorkspaceTokens.softOrange,
          icon: Icons.rate_review_outlined,
        );
      case HomeActivityType.taskInProgress:
        return (
          fg: AppColors.purple500,
          bg: AppColors.lightPurpleColor,
          icon: Icons.timelapse_rounded,
        );
      case HomeActivityType.taskAssigned:
        return (
          fg: AppColors.primaryColor,
          bg: AppColors.lightPurpleColor,
          icon: Icons.assignment_outlined,
        );
      case HomeActivityType.handoffReceived:
      case HomeActivityType.handoffResponded:
        return (
          fg: HomeDesignTokens.amberText,
          bg: HomeDesignTokens.amberBg,
          icon: Icons.swap_horiz_rounded,
        );
    }
  }
}
