import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class ProfileStatsCard extends StatelessWidget {
  final int projectsCount;
  final int activeProjectsCount;
  final int completedProjectsCount;

  const ProfileStatsCard({
    super.key,
    required this.projectsCount,
    this.activeProjectsCount = 0,
    this.completedProjectsCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 10.w),
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: semantic.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(
                value: '$projectsCount',
                label: ar ? 'إجمالي المشاريع' : 'Total Projects',
                valueColor: semantic.textPrimary,
              ),
            ),
            VerticalDivider(color: semantic.divider, thickness: 1, width: 1.w),
            Expanded(
              child: _StatColumn(
                value: '$activeProjectsCount',
                label: ar ? 'النشطة' : 'Active',
                valueColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            VerticalDivider(color: semantic.divider, thickness: 1, width: 1.w),
            Expanded(
              child: _StatColumn(
                value: '$completedProjectsCount',
                label: ar ? 'المكتملة' : 'Completed',
                valueColor: semantic.success,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;

  const _StatColumn({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyles.title2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          label,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: semantic.textSecondary,
          ),
        ),
      ],
    );
  }
}
