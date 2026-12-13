import 'dart:math' as math;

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
          child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
        ),
        if (!isDark)
          Positioned.fill(
            child: IgnorePointer(
              child: Image.asset(
                AppAssets.homeBackground,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                excludeFromSemantics: true,
              ),
            ),
          ),
        child,
      ],
    );
  }
}

class _TeamnaAtmospherePainter extends CustomPainter {
  const _TeamnaAtmospherePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Warm cream foundation with subtle top-to-bottom warmth gradient.
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFDF5EE),
          AppColors.backgroundColor,
          Color(0xFFF9ECE0),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Top-right soft purple ambient illumination.
    final topRightCenter = Offset(size.width * 0.92, size.height * 0.06);
    final topRightRadius = size.width * 0.72;
    canvas.drawCircle(
      topRightCenter,
      topRightRadius,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                AppColors.purple500.withValues(alpha: 0.16),
                AppColors.primaryColor.withValues(alpha: 0.06),
                Colors.transparent,
              ],
              stops: const [0.0, 0.45, 1.0],
            ).createShader(
              Rect.fromCircle(center: topRightCenter, radius: topRightRadius),
            ),
    );

    // Top-left delicate warm peach-lavender corner glow.
    final topLeftCenter = Offset(size.width * 0.04, size.height * 0.18);
    final topLeftRadius = size.width * 0.55;
    canvas.drawCircle(
      topLeftCenter,
      topLeftRadius,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                AppColors.orangeColor.withValues(alpha: 0.09),
                const Color(0xFFE9DEFA).withValues(alpha: 0.14),
                Colors.transparent,
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(
              Rect.fromCircle(center: topLeftCenter, radius: topLeftRadius),
            ),
    );

    // Mid-screen soft lavender atmospheric wash behind Applications / Journey.
    final midCenter = Offset(size.width * 0.5, size.height * 0.56);
    final midRadius = size.width * 0.85;
    canvas.drawCircle(
      midCenter,
      midRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.lightPurpleColor.withValues(alpha: 0.45),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: midCenter, radius: midRadius)),
    );

    // Bottom-right soft ambient corner glow.
    final bottomCenter = Offset(size.width * 0.88, size.height * 0.9);
    final bottomRadius = size.width * 0.62;
    canvas.drawCircle(
      bottomCenter,
      bottomRadius,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                AppColors.purple500.withValues(alpha: 0.11),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: bottomCenter, radius: bottomRadius),
            ),
    );

    // Subtle organic wave path at top-right for editorial depth.
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.primaryColor.withValues(alpha: 0.06);

    final wavePath = Path()
      ..moveTo(size.width * 0.35, 0)
      ..quadraticBezierTo(
        size.width * 0.65,
        size.height * 0.09,
        size.width,
        size.height * 0.05,
      );
    canvas.drawPath(wavePath, wavePaint);

    final wavePath2 = Path()
      ..moveTo(size.width * 0.48, 0)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.13,
        size.width,
        size.height * 0.095,
      );
    canvas.drawPath(wavePath2, wavePaint);

    // Delicate geometric orbit ring in the upper corner.
    final ringCenter = Offset(size.width * 0.88, size.height * 0.09);
    canvas.drawCircle(
      ringCenter,
      size.width * 0.22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.purple500.withValues(alpha: 0.07),
    );

    // Subtle organic dot cluster texture.
    final dotPaint = Paint()
      ..color = AppColors.primaryColor.withValues(alpha: 0.045);
    for (var i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) + 0.35;
      final r = size.width * 0.16;
      canvas.drawCircle(
        Offset(
          size.width * 0.12 + math.cos(angle) * r * 0.4,
          size.height * 0.34 + math.sin(angle) * r * 0.4,
        ),
        2.2,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Non-interactive ambient ring/glow motif used inside hero & header surfaces.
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
                    color: AppColors.primaryColor.withValues(alpha: 0.78),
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
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5.sp,
                  ),
                ),
                SizedBox(width: 3.w),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 10.5.sp,
                  color: AppColors.primaryColor,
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
