import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

abstract final class WorkspaceTokens {
  static double get cardRadius => 20.r;
  static double get innerRadius => 14.r;
  static double get sheetRadius => 26.r;
  static double get pillRadius => AppSizes.radiusRound;

  static const Duration fastDuration = Duration(milliseconds: 160);
  static const Duration mediumDuration = Duration(milliseconds: 220);

  static const Color softSurfaceTint = Color(0xFFF8F6FC);
  static const Color softSlate = Color(0xFFF1F5F9);
  static const Color slateText = Color(0xFF64748B);
  static const Color softOrange = Color(0xFFFFF1E4);

  static BoxDecoration cardDecoration({
    BuildContext? context,
    Color? color,
    Color? borderColor,
    double? radius,
    bool elevated = true,
  }) {
    final isDark =
        context != null && Theme.of(context).brightness == Brightness.dark;
    final effectiveSurface = context == null
        ? AppColors.whiteColor
        : context.appColors.card;
    final effectiveBorder = context == null
        ? AppColors.bordercl
        : context.appColors.border;
    return BoxDecoration(
      color: color ?? effectiveSurface,
      borderRadius: BorderRadius.circular(radius ?? cardRadius),
      border: Border.all(color: borderColor ?? effectiveBorder),
      boxShadow: elevated
          ? [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.18)
                    : AppColors.primaryColor.withValues(alpha: 0.045),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    );
  }

  static TextStyle headingStyle({
    BuildContext? context,
    double? fontSize,
    Color? color,
  }) => TextStyles.title2.copyWith(
    fontFamily: AppFonts.Poppins,
    color: color ?? (context?.appColors.textPrimary ?? AppColors.textColor),
    fontWeight: FontWeight.w700,
    fontSize: fontSize ?? 18.sp,
  );

  static TextStyle sectionTitleStyle({BuildContext? context, Color? color}) =>
      TextStyles.body.copyWith(
        fontFamily: AppFonts.Poppins,
        color: color ?? (context?.appColors.textPrimary ?? AppColors.textColor),
        fontWeight: FontWeight.w700,
        fontSize: 16.sp,
      );

  static TextStyle cardTitleStyle({
    BuildContext? context,
    Color? color,
    double? fontSize,
  }) => TextStyles.body.copyWith(
    fontFamily: AppFonts.Poppins,
    color: color ?? (context?.appColors.textPrimary ?? AppColors.textColor),
    fontWeight: FontWeight.w700,
    fontSize: fontSize ?? 15.sp,
  );

  static TextStyle bodyStyle({
    BuildContext? context,
    Color? color,
    double? fontSize,
  }) => TextStyles.caption.copyWith(
    fontFamily: AppFonts.Poppins,
    color: color ?? (context?.appColors.textPrimary ?? AppColors.textColor),
    fontSize: fontSize ?? 13.sp,
    height: 1.45,
  );

  static TextStyle captionStyle({
    BuildContext? context,
    Color? color,
    double? fontSize,
    FontWeight fontWeight = FontWeight.w500,
  }) => TextStyles.caption2.copyWith(
    fontFamily: AppFonts.Poppins,
    color: color ?? (context?.appColors.textSecondary ?? AppColors.greyColor),
    fontSize: fontSize ?? 11.5.sp,
    fontWeight: fontWeight,
  );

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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String formatRelativeTime(DateTime timestamp, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(timestamp);
    if (diff.inSeconds < 60 && !diff.isNegative) return 'Just now';
    if (diff.inMinutes < 60 && !diff.isNegative)
      return '${diff.inMinutes}m ago';
    if (diff.inHours < 24 && !diff.isNegative) return '${diff.inHours}h ago';
    if (diff.inDays == 1 && !diff.isNegative) return 'Yesterday';
    if (diff.inDays < 7 && !diff.isNegative) return '${diff.inDays}d ago';
    return formatShortDate(timestamp);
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
    return formatShortDate(dueDate);
  }

  static String formatLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed
        .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m.group(0)}')
        .split(RegExp(r'[\s_-]+'))
        .where((e) => e.isNotEmpty)
        .map((e) => '${e[0].toUpperCase()}${e.substring(1).toLowerCase()}')
        .join(' ');
  }

  static String initialsFor(String name, {String fallback = '?'}) {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return fallback;
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return fallback;
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
