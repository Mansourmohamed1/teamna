import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_overview_summary.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';

class ProjectProgressCard extends StatelessWidget {
  final WorkspaceOverviewSummary summary;

  const ProjectProgressCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String label(String english, String arabic) => isArabic ? arabic : english;
    final pct = summary.completionPercentage.clamp(0.0, 100.0);
    final progressRatio = pct / 100.0;
    final isComplete =
        summary.totalActiveTasks > 0 &&
        summary.completedActiveTasks == summary.totalActiveTasks;
    final ringColor = isComplete
        ? (isDark ? semantic.success : AppColors.greenColor)
        : (isDark ? semantic.selected : AppColors.primaryColor);

    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.isLeader
                          ? label('Project Progress', 'تقدم المشروع')
                          : label('Your Task Progress', 'تقدم مهامك'),
                      style: TextStyles.body.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 16.sp,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      summary.isLeader
                          ? label(
                              'Active persisted project tasks',
                              'مهام المشروع النشطة',
                            )
                          : label(
                              'Tasks assigned to you',
                              'المهام المسندة إليك',
                            ),
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: isComplete
                      ? (isDark
                            ? semantic.success.withValues(alpha: 0.16)
                            : AppColors.lightGreenColor)
                      : (isDark
                            ? semantic.selectedSurface
                            : AppColors.lightPurpleColor),
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Text(
                  '${pct.round()}%',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: isComplete
                        ? (isDark ? semantic.success : AppColors.greenColor)
                        : (isDark ? semantic.selected : AppColors.primaryColor),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progressRatio),
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                builder: (context, animatedValue, _) {
                  return SizedBox(
                    width: 88.w,
                    height: 88.w,
                    child: CustomPaint(
                      painter: _ProgressRingPainter(
                        progress: animatedValue,
                        trackColor: isDark
                            ? semantic.selectedSurface
                            : AppColors.lightPurpleColor,
                        progressColor: ringColor,
                        strokeWidth: 9.w,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${(animatedValue * 100).round()}%',
                              style: TextStyles.title2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 18.sp,
                              ),
                            ),
                            Text(
                              label('done', 'مكتمل'),
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: 10.5.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              SizedBox(width: 18.w),
              Expanded(
                child: Column(
                  children: [
                    _MetricRow(
                      dotColor: AppColors.greenColor,
                      label: label('Completed', 'المكتملة'),
                      value: '${summary.completedActiveTasks}',
                    ),
                    SizedBox(height: 8.h),
                    _MetricRow(
                      dotColor: AppColors.orangeColor,
                      label: label('Remaining', 'المتبقية'),
                      value: '${summary.remainingActiveTasks}',
                    ),
                    SizedBox(height: 8.h),
                    _MetricRow(
                      dotColor: AppColors.primaryColor,
                      label: label('Total active', 'إجمالي النشطة'),
                      value: '${summary.totalActiveTasks}',
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!summary.isLeader &&
              summary.developerContributionPercentage != null &&
              summary.projectTotalActiveTasksForContribution != null) ...[
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: isDark
                    ? semantic.selectedSurface
                    : const Color(0xFFF9F7FD),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.purple500.withValues(alpha: 0.16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.insights_rounded,
                        size: 15.sp,
                        color: AppColors.primaryColor,
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          label('Project Contribution', 'المساهمة في المشروع'),
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                      Text(
                        '${summary.developerContributionPercentage!.round()}%',
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    child: LinearProgressIndicator(
                      value: (summary.developerContributionPercentage! / 100.0)
                          .clamp(0.0, 1.0),
                      minHeight: 5.h,
                      backgroundColor: isDark
                          ? semantic.selectedSurface
                          : AppColors.lightPurpleColor,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.purple500,
                      ),
                    ),
                  ),
                  SizedBox(height: 5.h),
                  Text(
                    isArabic
                        ? 'أكملت ${summary.completedActiveTasks} من ${summary.projectTotalActiveTasksForContribution} مهام نشطة في المشروع.'
                        : 'You completed ${summary.completedActiveTasks} of '
                              '${summary.projectTotalActiveTasksForContribution} active project tasks.',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 14.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: summary.blockedCount > 0
                  ? (isDark
                        ? semantic.error.withValues(alpha: 0.16)
                        : AppColors.lighRedColor.withValues(alpha: 0.48))
                  : (isDark ? semantic.surface : const Color(0xFFF6F4FB)),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Icon(
                  summary.blockedCount > 0
                      ? Icons.warning_amber_rounded
                      : (isComplete
                            ? Icons.task_alt_rounded
                            : Icons.auto_graph_rounded),
                  size: 16.sp,
                  color: summary.blockedCount > 0
                      ? AppColors.redColor
                      : (isComplete
                            ? AppColors.greenColor
                            : AppColors.primaryColor),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    isArabic
                        ? _arabicProgressMessage(summary)
                        : summary.contextualProgressMessage,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _arabicProgressMessage(WorkspaceOverviewSummary summary) {
  if (summary.totalActiveTasks == 0) {
    return summary.isLeader
        ? 'لا توجد مهام نشطة بعد.'
        : 'لا توجد مهام مسندة إليك بعد.';
  }
  if (summary.completedActiveTasks == summary.totalActiveTasks) {
    return summary.isLeader
        ? 'اكتملت جميع مهام المشروع النشطة.'
        : 'اكتملت جميع مهامك المسندة.';
  }
  if (summary.blockedCount > 0) {
    return 'عدد المهام المتوقفة التي تحتاج إلى مراجعة ${summary.blockedCount}.';
  }
  if (summary.overdueTasks.isNotEmpty) {
    return 'عدد المهام المتأخرة ${summary.overdueTasks.length}.';
  }
  return 'عدد المهام النشطة المتبقية ${summary.remainingActiveTasks}.';
}

class _MetricRow extends StatelessWidget {
  final Color dotColor;
  final String label;
  final String value;

  const _MetricRow({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8.w,
          height: 8.w,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            label,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12.sp,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyles.caption.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 13.5.sp,
          ),
        ),
      ],
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
