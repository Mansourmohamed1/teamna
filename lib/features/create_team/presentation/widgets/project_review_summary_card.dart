import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class ProjectReviewSummaryCard extends StatelessWidget {
  final String projectName;
  final String domain;
  final String mainTrack;
  final String stack;
  final String openSeats;
  final String commitment;
  final String terms;
  final String exitHandoff;
  final String? coverImageUrl;
  final String? localCoverImagePath;

  const ProjectReviewSummaryCard({
    super.key,
    required this.projectName,
    required this.domain,
    this.mainTrack = '',
    required this.stack,
    required this.openSeats,
    required this.commitment,
    required this.terms,
    required this.exitHandoff,
    this.coverImageUrl,
    this.localCoverImagePath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProjectCoverImage(
            imageUrl: coverImageUrl,
            localFilePath: localCoverImagePath,
            domain: domain,
            projectTitle: projectName,
            aspectRatio: 16 / 8.5,
          ),
          Padding(
            padding: EdgeInsets.all(AppSizes.xl.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        projectName,
                        style: TextStyles.title2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: AppSizes.sm.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.purple500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusRound,
                        ),
                      ),
                      child: Text(
                        domain,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppSizes.lg.h),
                if (mainTrack.trim().isNotEmpty) ...[
                  _ReviewDetailRow(label: 'Main track', value: mainTrack),
                  SizedBox(height: 14.h),
                ],
                _ReviewDetailRow(label: 'Stack', value: stack),
                SizedBox(height: 14.h),
                _ReviewDetailRow(label: 'Open seats', value: openSeats),
                SizedBox(height: 14.h),
                _ReviewDetailRow(label: 'Commitment', value: commitment),
                SizedBox(height: 14.h),
                _ReviewDetailRow(label: 'Terms', value: terms),
                SizedBox(height: 14.h),
                _ReviewDetailRow(label: 'Exit handoff', value: exitHandoff),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(width: AppSizes.md.w),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
