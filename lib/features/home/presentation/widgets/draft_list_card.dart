import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';

class DraftListCard extends StatelessWidget {
  final HomeProjectEntity draft;
  final VoidCallback onTap;

  const DraftListCard({super.key, required this.draft, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: semantic.card,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: semantic.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    draft.projectName,
                    style: TextStyles.body.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                DraftBadge(),
              ],
            ),
            if (draft.problemStatement.trim().isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text(
                draft.problemStatement,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            if (draft.techStack.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: draft.techStack
                    .take(3)
                    .map(
                      (tech) => Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: context.appColors.elevatedSurface,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Text(
                          tech,
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 11.sp,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            SizedBox(height: 12.h),
            Row(
              children: [
                Text(
                  draft.domainId.isEmpty ? 'General' : draft.domainId,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.blurcl,
                  ),
                ),
                const Spacer(),
                Text(
                  'View & Edit →',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DraftBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.yellowColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        'Draft',
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: AppColors.orangeColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
