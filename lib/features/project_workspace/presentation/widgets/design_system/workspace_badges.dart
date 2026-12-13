import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceStatusBadge extends StatelessWidget {
  const WorkspaceStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
    this.showDot = false,
    this.compact = false,
  });

  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;
  final bool showDot;
  final bool compact;

  factory WorkspaceStatusBadge.projectStatus(String rawStatus) {
    final normalized = rawStatus.trim().toLowerCase();
    return switch (normalized) {
      'published' || 'active' => WorkspaceStatusBadge(
        label: normalized == 'active' ? 'Active' : 'Published',
        color: AppColors.greenColor,
        backgroundColor: AppColors.lightGreenColor,
        showDot: true,
      ),
      'completed' => const WorkspaceStatusBadge(
        label: 'Completed',
        color: AppColors.primaryColor,
        backgroundColor: AppColors.lightPurpleColor,
        showDot: true,
      ),
      'archived' => const WorkspaceStatusBadge(
        label: 'Archived',
        color: AppColors.greyColor,
        backgroundColor: Color(0xFFF1F5F9),
        showDot: true,
      ),
      _ => WorkspaceStatusBadge(
        label: normalized.isEmpty
            ? 'Draft'
            : '${normalized[0].toUpperCase()}${normalized.substring(1)}',
        color: AppColors.orangeColor,
        backgroundColor: const Color(0xFFFFF1E4),
        showDot: true,
      ),
    };
  }

  factory WorkspaceStatusBadge.applicationStatus(String rawStatus) {
    final normalized = rawStatus.trim().toLowerCase();
    return switch (normalized) {
      'accepted' => const WorkspaceStatusBadge(
        label: 'Accepted',
        color: AppColors.greenColor,
        backgroundColor: AppColors.lightGreenColor,
        icon: Icons.check_circle_rounded,
      ),
      'rejected' => const WorkspaceStatusBadge(
        label: 'Rejected',
        color: AppColors.redColor,
        backgroundColor: AppColors.lighRedColor,
        icon: Icons.cancel_rounded,
      ),
      _ => const WorkspaceStatusBadge(
        label: 'Pending',
        color: AppColors.orangeColor,
        backgroundColor: Color(0xFFFFF1E4),
        icon: Icons.schedule_rounded,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final normalizedLabel = label.trim().toLowerCase();
    final effectiveColor = isDark
        ? (color == AppColors.primaryColor
              ? semantic.selected
              : color == AppColors.greyColor
              ? semantic.textSecondary
              : color)
        : color;
    final effectiveBackground = isDark
        ? switch (normalizedLabel) {
            'accepted' ||
            'active' ||
            'completed' => semantic.success.withValues(alpha: 0.16),
            'rejected' || 'blocked' => semantic.error.withValues(alpha: 0.16),
            'pending' ||
            'draft' ||
            'archived' => semantic.warning.withValues(alpha: 0.12),
            _ => backgroundColor ?? semantic.selectedSurface,
          }
        : backgroundColor ?? color.withValues(alpha: 0.12);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8.w : 10.w,
        vertical: compact ? 3.5.h : 5.h,
      ),
      decoration: BoxDecoration(
        color: effectiveBackground,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 11.sp : 13.sp, color: effectiveColor),
            SizedBox(width: 4.w),
          ] else if (showDot) ...[
            Container(
              width: compact ? 6.w : 7.w,
              height: compact ? 6.w : 7.w,
              decoration: BoxDecoration(
                color: effectiveColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 5.w),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: effectiveColor,
                fontWeight: FontWeight.w700,
                fontSize: compact ? 10.5.sp : 11.5.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WorkspaceTagPill extends StatelessWidget {
  const WorkspaceTagPill({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.backgroundColor,
    this.onTap,
    this.onRemove,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final fg = color ?? (isDark ? semantic.selected : AppColors.primaryColor);
    final configuredBackground = backgroundColor;
    final bg = isDark
        ? (configuredBackground == AppColors.lightGreenColor
              ? semantic.success.withValues(alpha: 0.16)
              : configuredBackground == AppColors.lighRedColor
              ? semantic.error.withValues(alpha: 0.16)
              : configuredBackground == WorkspaceTokens.softOrange ||
                    configuredBackground == const Color(0xFFFFF1E4)
              ? semantic.warning.withValues(alpha: 0.16)
              : configuredBackground == AppColors.lightPurpleColor ||
                    configuredBackground == WorkspaceTokens.softSlate ||
                    configuredBackground == const Color(0xFFF1F5F9)
              ? semantic.selectedSurface
              : configuredBackground ?? semantic.selectedSurface)
        : (configuredBackground ?? AppColors.lightPurpleColor);
    final child = Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.sp, color: fg),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: fg,
                fontWeight: FontWeight.w600,
                fontSize: 11.sp,
              ),
            ),
          ),
          if (onRemove != null) ...[
            SizedBox(width: 4.w),
            GestureDetector(
              onTap: onRemove,
              child: Icon(Icons.close_rounded, size: 13.sp, color: fg),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }
}
