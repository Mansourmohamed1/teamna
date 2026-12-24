import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class WorkspacePrimaryButton extends StatelessWidget {
  const WorkspacePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.compact = false,
    this.fullWidth = true,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool compact;
  final bool fullWidth;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final button = SizedBox(
      height: compact ? 40.h : 48.h,
      width: fullWidth ? double.infinity : null,
      child: ElevatedButton(
        onPressed: effectiveOnPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? AppColors.primaryColor,
          disabledBackgroundColor: (backgroundColor ?? AppColors.primaryColor)
              .withValues(alpha: 0.5),
          foregroundColor: AppColors.whiteColor,
          disabledForegroundColor: AppColors.whiteColor.withValues(alpha: 0.9),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: compact ? 14.w : 18.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 12.r : 14.r),
          ),
        ),
        child: _ButtonContent(
          label: label,
          icon: icon,
          isLoading: isLoading,
          color: AppColors.whiteColor,
          compact: compact,
        ),
      ),
    );
    return button;
  }
}

class WorkspaceSecondaryButton extends StatelessWidget {
  const WorkspaceSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.compact = false,
    this.fullWidth = true,
    this.tinted = false,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool compact;
  final bool fullWidth;
  final bool tinted;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = foregroundColor ?? colors.primary;
    return SizedBox(
      height: compact ? 40.h : 48.h,
      width: fullWidth ? double.infinity : null,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: tinted
              ? semantic.selectedSurface
              : (isDark ? semantic.card : AppColors.whiteColor),
          foregroundColor: fg,
          elevation: 0,
          side: BorderSide(
            color: tinted
                ? colors.primary.withValues(alpha: isDark ? 0.25 : 0.0)
                : (isDark
                      ? semantic.border
                      : colors.primary.withValues(alpha: 0.16)),
          ),
          padding: EdgeInsets.symmetric(horizontal: compact ? 14.w : 18.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 12.r : 14.r),
          ),
        ),
        child: _ButtonContent(
          label: label,
          icon: icon,
          isLoading: isLoading,
          color: fg,
          compact: compact,
        ),
      ),
    );
  }
}

class WorkspaceDangerButton extends StatelessWidget {
  const WorkspaceDangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.compact = false,
    this.fullWidth = true,
    this.solid = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool compact;
  final bool fullWidth;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = solid
        ? semantic.error
        : semantic.error.withValues(alpha: isDark ? 0.20 : 0.11);
    final fg = solid ? AppColors.whiteColor : semantic.error;
    return SizedBox(
      height: compact ? 40.h : 48.h,
      width: fullWidth ? double.infinity : null,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.55),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: compact ? 14.w : 18.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 12.r : 14.r),
          ),
        ),
        child: _ButtonContent(
          label: label,
          icon: icon,
          isLoading: isLoading,
          color: fg,
          compact: compact,
        ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.color,
    required this.compact,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 15.w,
            height: 15.w,
            child: const AppLoadingIndicator(),
          ),
          SizedBox(width: 8.w),
        ] else if (icon != null) ...[
          Icon(icon, size: compact ? 16.sp : 18.sp, color: color),
          SizedBox(width: 7.w),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: compact ? 12.5.sp : 14.sp,
            ),
          ),
        ),
      ],
    );
  }
}
