import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeDraftsStrip extends StatelessWidget {
  const HomeDraftsStrip({
    super.key,
    required this.draftCount,
    required this.onTap,
  });

  final int draftCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (draftCount <= 0) return const SizedBox.shrink();

    final noun = draftCount == 1 ? 'draft project' : 'draft projects';
    return HomeGlassSurface(
      onTap: onTap,
      elevated: false,
      radius: 20.r,
      tintColor: AppColors.lightPurpleColor.withValues(alpha: 0.55),
      borderColor: AppColors.primaryColor.withValues(alpha: 0.16),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
      child: Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: AppColors.lightPurpleColor,
              borderRadius: BorderRadius.circular(11.r),
            ),
            child: Icon(
              Icons.edit_note_rounded,
              color: AppColors.primaryColor,
              size: 20.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unpublished Drafts',
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.5.sp,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'You have $draftCount $noun saved privately.',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.5.sp,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
            child: Text(
              '$draftCount',
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.whiteColor,
                fontWeight: FontWeight.w700,
                fontSize: 11.sp,
              ),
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
}

class HomeDiscoveryShortcut extends StatelessWidget {
  const HomeDiscoveryShortcut({super.key, required this.onExploreTap});

  final VoidCallback onExploreTap;

  @override
  Widget build(BuildContext context) {
    return HomeGlassSurface(
      onTap: onExploreTap,
      elevated: false,
      radius: 20.r,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
      child: Row(
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: WorkspaceTokens.softOrange,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              Icons.explore_outlined,
              color: AppColors.orangeColor,
              size: 19.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Looking for a new team?',
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.sp,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  'Discover open roles in Explore',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.5.sp,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 13.sp,
            color: AppColors.orangeColor,
          ),
        ],
      ),
    );
  }
}
