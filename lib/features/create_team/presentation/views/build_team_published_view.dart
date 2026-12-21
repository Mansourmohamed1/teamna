import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/project_live_animation.dart';
import '../widgets/project_share_link_card.dart';

class BuildTeamPublishedView extends StatelessWidget {
  final String projectName;
  final String projectUrl;

  const BuildTeamPublishedView({
    super.key,
    this.projectName = 'Campus Carpool',
    this.projectUrl = '',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: TeamnaHomeBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.screenHorizontalPadding.w,
            ),
            child: Column(
              children: [
                const Spacer(flex: 2),

                const ProjectLiveAnimation(
                  lottieAssetPath: AppAssets.successJson,
                ),
                SizedBox(height: AppSizes.xxl.h),

                Text(
                  'Your project is live!',
                  textAlign: TextAlign.center,
                  style: TextStyles.headline2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: AppSizes.md.h),

                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.md.w),
                  child: Text(
                    '$projectName is now visible to matching developers. We will notify you when someone applies.',
                    textAlign: TextAlign.center,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ),
                SizedBox(height: AppSizes.xxl.h),

                ProjectShareLinkCard(projectUrl: projectUrl),

                const Spacer(flex: 3),

                AppButton(
                  text: 'Go to workspace',
                  width: double.infinity,
                  backgroundColor: AppColors.orangeColor,
                  foregroundColor: AppColors.whiteColor,
                  onPressed: () {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      RouteNames.projectWorkspace,
                      (route) => route.isFirst,
                    );
                  },
                ),
                SizedBox(height: AppSizes.md.h),
                AppButton(
                  text: 'Back to home',
                  width: double.infinity,
                  backgroundColor: context.appColors.surface,
                  foregroundColor: context.appColors.selected,
                  onPressed: () {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  },
                ),
                SizedBox(height: AppSizes.lg.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
