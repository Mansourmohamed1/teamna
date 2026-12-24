import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import '../../domain/entities/explore_project_entity.dart';

import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';

class ProjectOpenRoleCard extends StatelessWidget {
  final ExploreRoleEntity role;
  final VoidCallback? onApplyTap;
  final bool canApply;

  const ProjectOpenRoleCard({
    super.key,
    required this.role,
    this.onApplyTap,
    this.canApply = true,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final seatsRemaining = role.remainingSeats;
    final seatLabel = role.filled
        ? 'Filled'
        : role.totalSeats > 1
        ? '$seatsRemaining of ${role.totalSeats} seats open'
        : 'Open';

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: role.filled
              ? semantic.border
              : AppColors.primaryColor.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42.w,
            height: 42.w,
            decoration: BoxDecoration(
              color: role.filled
                  ? semantic.success.withValues(alpha: 0.14)
                  : semantic.selectedSurface,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              role.filled ? Icons.check_rounded : Icons.code_rounded,
              color: role.filled ? semantic.success : semantic.selected,
              size: 20.sp,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.body.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                  ),
                ),
                if (role.subtitle.trim().isNotEmpty) ...[
                  SizedBox(height: 1.h),
                  Text(
                    role.subtitle.trim(),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
                for (final priority in SkillPriority.values)
                  if (role.skills.any((skill) => skill.priority == priority))
                    Padding(
                      padding: EdgeInsets.only(top: 4.h),
                      child: Text(
                        '${(priority == SkillPriority.mustHave ? 'role_requirements.must_have' : 'role_requirements.nice_to_have').tr()}: ${role.skills.where((skill) => skill.priority == priority).map((skill) => skill.name).join(', ')}',
                        style: TextStyles.caption2.copyWith(
                          color: semantic.textSecondary,
                          fontSize: 11.sp,
                        ),
                      ),
                    ),
                SizedBox(height: 2.h),
                Text(
                  '${role.commitment} · $seatLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: role.filled
                        ? semantic.success
                        : semantic.textSecondary,
                    fontWeight: FontWeight.w500,
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          if (role.filled)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: semantic.success.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              ),
              child: Text(
                'Filled',
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.success,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.sp,
                ),
              ),
            )
          else if (canApply && onApplyTap != null)
            ElevatedButton(
              onPressed: onApplyTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orangeColor,
                foregroundColor: AppColors.whiteColor,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11.r),
                ),
              ),
              child: Text(
                'Apply',
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: AppColors.whiteColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.sp,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
