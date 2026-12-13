import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_buttons.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

typedef ApplicationEmptyState = HomeEmptyExperience;

class HomeEmptyExperience extends StatelessWidget {
  const HomeEmptyExperience({super.key, this.onExploreTap});

  final VoidCallback? onExploreTap;

  @override
  Widget build(BuildContext context) {
    return HomeGlassSurface(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Stack(
        alignment: Alignment.center,
        children: [
          PositionedDirectional(
            top: -16.h,
            child: HomeAmbientDecoration(
              size: 130.w,
              color: AppColors.purple500,
            ),
          ),
          Column(
            children: [
              const _JourneyIllustration(),
              SizedBox(height: 16.h),
              Text(
                'Your journey starts here.',
                textAlign: TextAlign.center,
                style: TextStyles.title2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 17.5.sp,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Discover open projects that match your skills, apply to join a team, and track every decision in real time.',
                textAlign: TextAlign.center,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12.sp,
                ).copyWith(height: 1.5),
              ),
              if (onExploreTap != null) ...[
                SizedBox(height: 18.h),
                WorkspacePrimaryButton(
                  label: 'Explore Projects',
                  icon: Icons.explore_rounded,
                  compact: true,
                  fullWidth: false,
                  onPressed: onExploreTap,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _JourneyIllustration extends StatelessWidget {
  const _JourneyIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 158.w,
      height: 92.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 88.w,
            height: 88.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lightPurpleColor.withValues(alpha: 0.8),
            ),
          ),
          PositionedDirectional(
            start: 10.w,
            top: 12.h,
            child: Transform.rotate(
              angle: -0.14,
              child: Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(13.r),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryColor.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.code_rounded,
                  color: AppColors.purple500,
                  size: 20.sp,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: 10.w,
            bottom: 8.h,
            child: Transform.rotate(
              angle: 0.14,
              child: Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: WorkspaceTokens.softOrange,
                  borderRadius: BorderRadius.circular(13.r),
                  border: Border.all(
                    color: AppColors.orangeColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.groups_rounded,
                  color: AppColors.orangeColor,
                  size: 20.sp,
                ),
              ),
            ),
          ),
          Container(
            width: 58.w,
            height: 58.w,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.purple500, AppColors.primaryColor],
              ),
              borderRadius: BorderRadius.circular(18.r),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              Icons.rocket_launch_rounded,
              color: AppColors.whiteColor,
              size: 27.sp,
            ),
          ),
        ],
      ),
    );
  }
}
