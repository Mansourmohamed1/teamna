import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';

class WizardStartChoice extends StatelessWidget {
  final bool isParsingCv;
  final String cvStageLabel;
  final VoidCallback onAutofillCv;
  final VoidCallback onFillManually;
  final VoidCallback onSkip;

  const WizardStartChoice({
    super.key,
    required this.isParsingCv,
    this.cvStageLabel = 'Reading your CV...',
    required this.onAutofillCv,
    required this.onFillManually,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: isParsingCv
                      ? null
                      : () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.arrow_back,
                    color: AppColors.blackColor2,
                  ),
                ),
                GestureDetector(
                  onTap: isParsingCv ? null : onSkip,
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      fontFamily: AppFonts.Poppins,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: AppColors.orangeColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24.h),
            Text(
              'Set up your profile',
              style: TextStyle(
                fontFamily: AppFonts.Poppins,
                fontSize: 26.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryColor,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Choose how you want to fill in your track, skills, and links.',
              style: TextStyle(
                fontFamily: AppFonts.Poppins,
                fontSize: 14.sp,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 32.h),
            _ChoiceCard(
              icon: Icons.auto_awesome,
              title: 'Autofill from CV',
              subtitle:
                  'Upload your PDF CV and we’ll fill your profile in seconds.',
              badge: 'Fastest',
              highlighted: true,
              isLoading: isParsingCv,
              onTap: isParsingCv ? null : onAutofillCv,
            ),
            if (isParsingCv) ...[
              SizedBox(height: 12.h),
              LinearProgressIndicator(),
              SizedBox(height: 6.h),
              Text(cvStageLabel, style: Theme.of(context).textTheme.bodySmall),
            ],
            SizedBox(height: AppSizes.md.h),
            _ChoiceCard(
              icon: Icons.edit_note_rounded,
              title: 'Fill manually',
              subtitle: 'Pick your initiative, track, and skills step by step.',
              onTap: isParsingCv ? null : onFillManually,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final bool highlighted;
  final bool isLoading;
  final VoidCallback? onTap;

  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.highlighted = false,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.all(18.r),
        decoration: BoxDecoration(
          color: highlighted
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: highlighted ? AppColors.primaryColor : Colors.grey.shade200,
            width: highlighted ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48.r,
              height: 48.r,
              decoration: BoxDecoration(
                color: highlighted
                    ? AppColors.primaryColor
                    : AppColors.lightPurpleColor,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: isLoading
                  ? Padding(
                      padding: EdgeInsets.all(12.r),
                      child: const AppLoadingIndicator(),
                    )
                  : Icon(
                      icon,
                      color: highlighted
                          ? Colors.white
                          : AppColors.primaryColor,
                      size: 24.r,
                    ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: AppFonts.Poppins,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (badge != null) ...[
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.orangeColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              fontFamily: AppFonts.Poppins,
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.orangeColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    isLoading ? 'Reading your CV...' : subtitle,
                    style: TextStyle(
                      fontFamily: AppFonts.Poppins,
                      fontSize: 12.5.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}
