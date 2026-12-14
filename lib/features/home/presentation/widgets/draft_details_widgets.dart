import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_pill_chiphs.dart';

class DraftHeaderCard extends StatelessWidget {
  final HomeProjectEntity draft;

  const DraftHeaderCard({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: semantic.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProjectCoverImage(
            imageUrl: draft.imageUrl,
            domain: draft.domainId,
            projectTitle: draft.projectName,
            aspectRatio: 16 / 8.5,
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        draft.projectName,
                        style: TextStyles.title2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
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
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    DraftPillChip(
                      label: draft.domainId.isEmpty
                          ? 'General'
                          : draft.domainId,
                      bgColor: AppColors.purple500.withValues(alpha: 0.12),
                      textColor: AppColors.primaryColor,
                    ),
                    DraftPillChip(
                      label: '${draft.hoursPerWeek} · ${draft.duration}',
                      bgColor: context.appColors.elevatedSurface,
                      textColor: Theme.of(context).colorScheme.onSurface,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
