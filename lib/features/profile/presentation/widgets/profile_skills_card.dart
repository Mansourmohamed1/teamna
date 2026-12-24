import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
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
    final primary = Theme.of(context).colorScheme.primary;
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                ar ? 'المهارات' : 'Skills',
                style: TextStyles.caption.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (hasSkills)
                Text(
                  ar ? '${skills.length} مهارة' : '${skills.length} skills',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textSecondary,
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),

          if (hasSkills)
            Wrap(
              spacing: 7.w,
              runSpacing: 7.h,
              children: skills.map((skill) {
                final isPrimary =
                    primarySkill.isNotEmpty && skill == primarySkill;

                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: isPrimary ? primary : semantic.selectedSurface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    border: Border.all(
                      color: isPrimary
                          ? primary
                          : primary.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isPrimary) ...[
                        Icon(
                          Icons.star_rounded,
                          size: 13.sp,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                        SizedBox(width: 4.w),
                      ],
                      Text(
                        skill,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: isPrimary
                              ? Theme.of(context).colorScheme.onPrimary
                              : primary,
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
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: semantic.inputBackground,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              ),
              child: Text(
                ar ? 'لم تتم إضافة مهارات بعد' : 'No skills added yet',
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
