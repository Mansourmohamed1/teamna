import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

/// Fixed atmospheric backdrop for the TEAMNA — DREAM TO BUILD Home experience.
///
/// Uses lightweight radial gradients and a single [RepaintBoundary] vector
/// painter (no expensive per-frame blur layers) so scrolling stays responsive.
class TeamnaHomeBackground extends StatelessWidget {
  const TeamnaHomeBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
                IgnorePointer(
                  child: isDark
                      ? Opacity(
                          opacity: 0.14,
                          child: ColorFiltered(
                            colorFilter: ColorFilter.mode(
                              Theme.of(context).colorScheme.primary,
                              BlendMode.srcATop,
                            ),
                            child: Image.asset(
                              AppAssets.homeBackground,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              excludeFromSemantics: true,
                            ),
                          ),
                        )
                      : Image.asset(
                          AppAssets.homeBackground,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          excludeFromSemantics: true,
                        ),
                ),
                if (isDark)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.85, -0.92),
                          radius: 0.95,
                          colors: [
                            Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.18),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class HomeAmbientDecoration extends StatelessWidget {
  const HomeAmbientDecoration({
    super.key,
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.26),
              color.withValues(alpha: 0.06),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

/// Translucent floating surface tuned for high contrast over [TeamnaHomeBackground].
class HomeGlassSurface extends StatefulWidget {
  const HomeGlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.tintColor,
    this.borderColor,
    this.elevated = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final Color? tintColor;
  final Color? borderColor;
  final bool elevated;
  final VoidCallback? onTap;

  @override
  State<HomeGlassSurface> createState() => _HomeGlassSurfaceState();
}

class _HomeGlassSurfaceState extends State<HomeGlassSurface> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final effectiveRadius = widget.radius ?? 22.r;
    final card = Container(
      decoration: BoxDecoration(
        color:
            widget.tintColor ??
            (isDark
                ? semantic.card
                : AppColors.whiteColor.withValues(alpha: 0.90)),
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(
          color:
              widget.borderColor ??
              (isDark
                  ? semantic.border
                  : AppColors.whiteColor.withValues(alpha: 0.95)),
          width: 1.2,
        ),
        boxShadow: widget.elevated
            ? [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.065),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(effectiveRadius),
        child: widget.onTap == null
            ? Padding(
                padding: widget.padding ?? EdgeInsets.all(16.w),
                child: widget.child,
              )
            : InkWell(
                onTap: widget.onTap,
                onTapDown: (_) => setState(() => _pressed = true),
                onTapUp: (_) => setState(() => _pressed = false),
                onTapCancel: () => setState(() => _pressed = false),
                borderRadius: BorderRadius.circular(effectiveRadius),
                child: Padding(
                  padding: widget.padding ?? EdgeInsets.all(16.w),
                  child: widget.child,
                ),
              ),
      ),
    );

    if (widget.onTap == null) return card;

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: card,
    );
  }
}

/// Editorial section heading used across all Home sections.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.count,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final int? count;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Montserrat,
                    color: Theme.of(context).colorScheme.primary.withValues(
                      alpha: 0.88,
                    ),
                    fontWeight: FontWeight.w700,
                    fontSize: 10.sp,
                    letterSpacing: 1.1,
                  ),
                ),
                SizedBox(height: 2.h),
              ],
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.title2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: context.appColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 18.sp,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.5.w,
                        vertical: 2.5.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusRound,
                        ),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.sp,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                SizedBox(height: 2.h),
                Text(
                  subtitle!,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: context.appColors.textSecondary,
                    fontSize: 11.5.sp,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: context.appColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5.sp,
                  ),
                ),
                SizedBox(width: 3.w),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 10.5.sp,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Semantic application status pill with subtle indicator dot/icon.
class HomeStatusIndicator extends StatelessWidget {
  const HomeStatusIndicator({
    super.key,
    required this.status,
    required this.label,
    this.compact = false,
  });

  final HomeApplicationStatus status;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = HomeDesignTokens.applicationStatusColors(status);
    return AnimatedContainer(
      duration: WorkspaceTokens.fastDuration,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8.5.w : 10.5.w,
        vertical: compact ? 3.5.h : 5.h,
      ),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
        border: Border.all(color: style.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 11.5.sp : 13.sp, color: style.fg),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: style.fg,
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
