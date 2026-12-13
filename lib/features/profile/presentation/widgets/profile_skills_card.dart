import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class ProfileSkillsCard extends StatelessWidget {
  final List<String> skills;
  final String primarySkill;

  const ProfileSkillsCard({
    super.key,
    required this.skills,
    required this.primarySkill,
  });

  @override
  Widget build(BuildContext context) {
    final hasSkills = skills.isNotEmpty;
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSizes.lg.w),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Skills',
                style: TextStyles.caption.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (hasSkills)
                Text(
                  '${skills.length} skills',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textSecondary,
                  ),
                ),
            ],
          ),
          SizedBox(height: AppSizes.md.h),

          if (hasSkills)
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: skills.map((skill) {
                final isPrimary =
                    primarySkill.isNotEmpty && skill == primarySkill;

                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: isPrimary
                        ? AppColors.primaryColor
                        : semantic.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    border: Border.all(
                      color: isPrimary
                          ? AppColors.primaryColor
                          : AppColors.purple500.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isPrimary) ...[
                        Icon(
                          Icons.star_rounded,
                          size: 13.sp,
                          color: AppColors.whiteColor,
                        ),
                        SizedBox(width: 4.w),
                      ],
                      Text(
                        skill,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: isPrimary
                              ? AppColors.whiteColor
                              : AppColors.primaryColor,
                          fontWeight: isPrimary
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            )
          else
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 14.h),
              decoration: BoxDecoration(
                color: semantic.inputBackground,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              ),
              child: Text(
                'No skills added yet',
                textAlign: TextAlign.center,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
