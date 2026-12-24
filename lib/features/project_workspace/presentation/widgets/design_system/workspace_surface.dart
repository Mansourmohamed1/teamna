import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceSurface extends StatefulWidget {
  const WorkspaceSurface({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.color,
    this.borderColor,
    this.elevated = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final Color? color;
  final Color? borderColor;
  final bool elevated;
  final VoidCallback? onTap;

  @override
  State<WorkspaceSurface> createState() => _WorkspaceSurfaceState();
}

class _WorkspaceSurfaceState extends State<WorkspaceSurface> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = widget.radius ?? WorkspaceTokens.cardRadius;
    final card = Container(
      decoration: WorkspaceTokens.cardDecoration(
        context: context,
        color: widget.color,
        borderColor: widget.borderColor,
        radius: effectiveRadius,
        elevated: widget.elevated,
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

class WorkspaceSectionHeader extends StatelessWidget {
  const WorkspaceSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.count,
    this.actionLabel,
    this.onActionTap,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final int? count;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              title,
              style: WorkspaceTokens.sectionTitleStyle(context: context),
            ),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: WorkspaceTokens.captionStyle(context: context),
          ),
        ],
      ],
    );
    final action =
        trailing ??
        (actionLabel != null && onActionTap != null
            ? TextButton(onPressed: onActionTap, child: Text(actionLabel!))
            : null);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (action == null) return heading;
        if (constraints.maxWidth < 320) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, action],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 8),
            Flexible(child: action),
          ],
        );
      },
    );
  }
}

class WorkspaceMetricCard extends StatelessWidget {
  const WorkspaceMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.softColor,
    this.subtitle,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color? softColor;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      onTap: onTap,
      padding: EdgeInsets.all(13.w),
      radius: 16.r,
      borderColor: selected ? color.withValues(alpha: 0.55) : null,
      color: selected ? color.withValues(alpha: 0.06) : context.appColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: softColor ?? color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9.r),
                ),
                child: Icon(icon, size: 16.sp, color: color),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyles.title2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 18.sp,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            SizedBox(height: 2.h),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 10.5.sp,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
