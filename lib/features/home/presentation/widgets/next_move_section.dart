import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class NextMoveSection extends StatelessWidget {
  const NextMoveSection({
    super.key,
    required this.items,
    required this.onActionTap,
  });

  final List<HomeNextActionItem> items;
  final ValueChanged<HomeNextActionItem> onActionTap;

  @override
  Widget build(BuildContext context) {
    final visible = items.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          eyebrow: 'Priority queue',
          title: 'Your Next Move',
          subtitle: items.isEmpty
              ? 'Curated priorities from your projects'
              : 'Actions ranked by urgency and recent updates',
          count: items.isNotEmpty ? items.length : null,
        ),
        SizedBox(height: 12.h),
        if (visible.isEmpty)
          HomeGlassSurface(
            elevated: false,
            radius: 18.r,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
            child: Row(
              children: [
                Container(
                  width: 42.w,
                  height: 42.w,
                  decoration: BoxDecoration(
                    color: HomeDesignTokens.greenBg,
                    borderRadius: BorderRadius.circular(13.r),
                  ),
                  child: Icon(
                    Icons.verified_rounded,
                    color: HomeDesignTokens.greenText,
                    size: 21.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'All caught up!',
                        style: WorkspaceTokens.cardTitleStyle(
                          context: context,
                          fontSize: 14.sp,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'No overdue tasks, pending handoffs, or urgent updates right now.',
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          fontSize: 11.5.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                HomeActionCard(
                  item: visible[i],
                  onTap: () => onActionTap(visible[i]),
                ),
                if (i < visible.length - 1) SizedBox(height: 9.h),
              ],
            ],
          ),
      ],
    );
  }
}

class HomeActionCard extends StatelessWidget {
  const HomeActionCard({super.key, required this.item, required this.onTap});

  final HomeNextActionItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(item);

    return HomeGlassSurface(
      onTap: onTap,
      elevated: false,
      radius: 18.r,
      tintColor: Color.lerp(
        AppColors.whiteColor.withValues(alpha: 0.90),
        style.bg,
        0.22,
      ),
      borderColor: style.fg.withValues(alpha: 0.16),
      padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 12.h),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: style.bg,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: style.fg.withValues(alpha: 0.18)),
            ),
            child: Icon(style.icon, color: style.fg, size: 19.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.5.sp,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.5.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.5.h),
            decoration: BoxDecoration(
              color: style.bg,
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
            child: Text(
              item.badgeLabel,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: style.fg,
                fontWeight: FontWeight.w700,
                fontSize: 10.5.sp,
              ),
            ),
          ),
          SizedBox(width: 5.w),
          Icon(Icons.arrow_forward_ios_rounded, size: 11.5.sp, color: style.fg),
        ],
      ),
    );
  }

  static ({Color fg, Color bg, IconData icon}) _styleFor(
    HomeNextActionItem item,
  ) {
    switch (item.type) {
      case HomeNextActionType.overdueTask:
        return (
          fg: HomeDesignTokens.redText,
          bg: HomeDesignTokens.redBg,
          icon: Icons.warning_amber_rounded,
        );
      case HomeNextActionType.pendingHandoff:
        return (
          fg: HomeDesignTokens.amberText,
          bg: HomeDesignTokens.amberBg,
          icon: Icons.swap_horiz_rounded,
        );
      case HomeNextActionType.acceptedApplication:
        return (
          fg: HomeDesignTokens.greenText,
          bg: HomeDesignTokens.greenBg,
          icon: Icons.celebration_outlined,
        );
      case HomeNextActionType.dueSoonTask:
        return (
          fg: AppColors.orangeColor,
          bg: WorkspaceTokens.softOrange,
          icon: Icons.event_available_rounded,
        );
      case HomeNextActionType.blockedTask:
        return (
          fg: HomeDesignTokens.redText,
          bg: HomeDesignTokens.redBg,
          icon: Icons.block_rounded,
        );
      case HomeNextActionType.rejectedApplication:
        return (
          fg: HomeDesignTokens.neutralText,
          bg: HomeDesignTokens.neutralBg,
          icon: Icons.assignment_turned_in_outlined,
        );
      case HomeNextActionType.draftProject:
        return (
          fg: AppColors.primaryColor,
          bg: AppColors.lightPurpleColor,
          icon: Icons.edit_note_rounded,
        );
    }
  }
}
