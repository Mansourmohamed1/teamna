import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeApplicationCard extends StatelessWidget {
  const HomeApplicationCard({
    super.key,
    required this.application,
    required this.onTap,
    this.featured = true,
  });

  final HomeApplicationItem application;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final statusColors = HomeDesignTokens.applicationStatusColors(
      application.status,
    );
    final updateDate = application.latestRelevantUpdate;
    final dateText = updateDate != null
        ? (application.reviewedAt != null
              ? 'Updated ${WorkspaceTokens.formatRelativeTime(updateDate)}'
              : 'Applied ${WorkspaceTokens.formatRelativeTime(updateDate)}')
        : 'Date unavailable';

    if (!featured) {
      return HomeGlassSurface(
        onTap: onTap,
        radius: 18.r,
        padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 12.h),
        borderColor: application.status == HomeApplicationStatus.accepted
            ? HomeDesignTokens.greenBorder
            : null,
        child: Row(
          children: [
            Container(
              width: 3.5.w,
              height: 46.h,
              decoration: BoxDecoration(
                color: statusColors.fg,
                borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              ),
            ),
            SizedBox(width: 10.w),
            HomeProjectIdentityAvatar(
              projectName: application.projectName,
              imageUrl: application.projectImageUrl,
              domain: application.projectDomain,
              size: 40.w,
              highlighted: application.status == HomeApplicationStatus.accepted,
            ),
            SizedBox(width: 11.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          application.projectName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.cardTitleStyle(
                            context: context,
                            fontSize: 14.sp,
                          ),
                        ),
                      ),
                      SizedBox(width: 6.w),
                      HomeStatusIndicator(
                        status: application.status,
                        label: application.statusLabel,
                        compact: true,
                      ),
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    '${application.roleTitle} · $dateText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                      fontSize: 11.sp,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    application.statusExplanation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.78),
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 6.w),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12.sp,
              color: AppColors.primaryColor,
            ),
          ],
        ),
      );
    }

    return HomeGlassSurface(
      onTap: onTap,
      radius: 22.r,
      padding: EdgeInsets.all(16.w),
      borderColor: application.status == HomeApplicationStatus.accepted
          ? HomeDesignTokens.greenBorder
          : statusColors.border.withValues(alpha: 0.7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeProjectIdentityAvatar(
                projectName: application.projectName,
                imageUrl: application.projectImageUrl,
                domain: application.projectDomain,
                size: 46.w,
                highlighted:
                    application.status == HomeApplicationStatus.accepted,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      application.projectName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.cardTitleStyle(
                        context: context,
                        fontSize: 15.5.sp,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      application.roleTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              HomeStatusIndicator(
                status: application.status,
                label: application.statusLabel,
                compact: true,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
            decoration: BoxDecoration(
              color: isDark
                  ? statusColors.fg.withValues(alpha: 0.16)
                  : statusColors.bg.withValues(alpha: 0.52),
              borderRadius: BorderRadius.circular(13.r),
              border: Border.all(
                color: isDark
                    ? statusColors.fg.withValues(alpha: 0.36)
                    : statusColors.border.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 1.h),
                  child: Icon(
                    statusColors.icon,
                    size: 15.sp,
                    color: statusColors.fg,
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    application.statusExplanation,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w500,
                    ).copyWith(height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 13.sp,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              SizedBox(width: 5.w),
              Expanded(
                child: Text(
                  dateText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.sp,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? semantic.selectedSurface
                      : AppColors.lightPurpleColor.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View Details',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: isDark
                            ? Colors.white
                            : AppColors.primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.sp,
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 10.sp,
                      color: isDark ? Colors.white : AppColors.primaryColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
