import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';

abstract final class WorkspaceOverviewStyle {
  static BoxDecoration cardDecoration({
    BuildContext? context,
    Color? borderColor,
  }) {
    final semantic = context == null ? null : context.appColors;
    return BoxDecoration(
      color: semantic?.card ?? AppColors.whiteColor,
      borderRadius: BorderRadius.circular(AppSizes.radiusXl),
      border: Border.all(
        color: borderColor ?? semantic?.border ?? AppColors.bordercl,
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryColor.withValues(alpha: 0.045),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  static Color statusColor(
    WorkspaceTaskStatus status, {
    BuildContext? context,
  }) {
    switch (status) {
      case WorkspaceTaskStatus.todo:
        return const Color(0xFF64748B);
      case WorkspaceTaskStatus.inProgress:
        return context != null &&
                Theme.of(context).brightness == Brightness.dark
            ? context.appColors.info
            : AppColors.purple500;
      case WorkspaceTaskStatus.inReview:
        return AppColors.orangeColor;
      case WorkspaceTaskStatus.blocked:
        return AppColors.redColor;
      case WorkspaceTaskStatus.done:
        return context != null &&
                Theme.of(context).brightness == Brightness.dark
            ? context.appColors.success
            : AppColors.greenColor;
    }
  }

  static Color statusSoftColor(
    WorkspaceTaskStatus status, {
    BuildContext? context,
  }) {
    final isDark =
        context != null && Theme.of(context).brightness == Brightness.dark;
    switch (status) {
      case WorkspaceTaskStatus.todo:
        return isDark
            ? context.appColors.selectedSurface
            : const Color(0xFFF1F5F9);
      case WorkspaceTaskStatus.inProgress:
        return isDark
            ? context.appColors.info.withValues(alpha: 0.16)
            : AppColors.lightPurpleColor;
      case WorkspaceTaskStatus.inReview:
        return isDark
            ? context.appColors.warning.withValues(alpha: 0.16)
            : const Color(0xFFFFF1E4);
      case WorkspaceTaskStatus.blocked:
        return isDark
            ? context.appColors.error.withValues(alpha: 0.16)
            : AppColors.lighRedColor;
      case WorkspaceTaskStatus.done:
        return isDark
            ? context.appColors.success.withValues(alpha: 0.16)
            : AppColors.lightGreenColor;
    }
  }

  static IconData statusIcon(WorkspaceTaskStatus status) {
    switch (status) {
      case WorkspaceTaskStatus.todo:
        return Icons.radio_button_unchecked_rounded;
      case WorkspaceTaskStatus.inProgress:
        return Icons.timelapse_rounded;
      case WorkspaceTaskStatus.inReview:
        return Icons.rate_review_outlined;
      case WorkspaceTaskStatus.blocked:
        return Icons.block_rounded;
      case WorkspaceTaskStatus.done:
        return Icons.check_circle_outline_rounded;
    }
  }

  static String formatRelativeTime(DateTime timestamp, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(timestamp);

    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Just now';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24 && !diff.isNegative) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1 && !diff.isNegative) {
      return 'Yesterday';
    }
    if (diff.inDays < 7 && !diff.isNegative) {
      return '${diff.inDays}d ago';
    }
    return formatShortDate(timestamp);
  }

  static String formatShortDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[date.month - 1];
    return '${date.day} $month ${date.year}';
  }

  static String formatDueLabel(DateTime dueDate, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final dayDiff = dueDay.difference(today).inDays;

    if (dayDiff < 0) {
      final overdueDays = dayDiff.abs();
      return overdueDays == 1 ? '1d overdue' : '${overdueDays}d overdue';
    }
    if (dayDiff == 0) return 'Due today';
    if (dayDiff == 1) return 'Due tomorrow';
    if (dayDiff <= 6) return 'Due in ${dayDiff}d';
    return 'Due ${formatShortDate(dueDate)}';
  }
}

class OverviewSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const OverviewSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyles.body.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 15.5.sp,
            ),
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 2.w),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11.sp,
                  color: primary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
