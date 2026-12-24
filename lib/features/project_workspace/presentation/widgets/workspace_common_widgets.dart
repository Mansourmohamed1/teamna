import 'package:flutter/material.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class WorkspacePill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const WorkspacePill(this.text, this.background, this.foreground, {super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final effectiveBackground = isDark
        ? (background == AppColors.lightGreenColor
              ? semantic.success.withValues(alpha: 0.16)
              : background == AppColors.lightPurpleColor ||
                    background == const Color(0xFFECE4FA)
              ? semantic.selectedSurface
              : background == AppColors.lighRedColor
              ? semantic.error.withValues(alpha: 0.16)
              : background == const Color(0xFFFFEFC9) ||
                    background == AppColors.yellowColor
              ? semantic.warning.withValues(alpha: 0.16)
              : semantic.selectedSurface)
        : background;
    final effectiveForeground = isDark
        ? (foreground == AppColors.primaryColor
              ? semantic.selected
              : foreground)
        : foreground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: effectiveBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyles.caption2.copyWith(
          color: effectiveForeground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class WorkspaceTinyAvatar extends StatelessWidget {
  final String initials;
  final Color color;
  final double size;
  final String? photoUrl;

  const WorkspaceTinyAvatar(
    this.initials,
    this.color, {
    super.key,
    this.size = 23,
    this.photoUrl,
  });

  @override
  Widget build(BuildContext context) => ProfilePhotoPreview(
    photoUrl: photoUrl,
    child: CircleAvatar(
      radius: size / 2,
      backgroundColor: color.withValues(alpha: .14),
      backgroundImage: photoUrl?.isNotEmpty == true
          ? NetworkImage(photoUrl!)
          : null,
      child: photoUrl?.isNotEmpty == true
          ? null
          : Text(
              initials.isEmpty ? '?' : initials.substring(0, 1).toUpperCase(),
              style: TextStyles.caption2.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
    ),
  );
}

class WorkspaceSurface extends StatelessWidget {
  const WorkspaceSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: context.appColors.border),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryColor.withValues(alpha: .035),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class WorkspaceSectionHeading extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const WorkspaceSectionHeading(
    this.title, {
    super.key,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        title,
        style: TextStyles.body.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      const Spacer(),
      if (action != null)
        TextButton(
          onPressed: onAction,
          child: Text(
            action!,
            style: TextStyles.caption.copyWith(
              color: AppColors.orangeColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
    ],
  );
}

class WorkspaceEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const WorkspaceEmptyState(
    this.title,
    this.subtitle, {
    super.key,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.primaryColor.withValues(alpha: .08)),
    ),
    child: Column(
      children: [
        Icon(icon, color: AppColors.primaryColor, size: 32),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyles.caption.copyWith(
            color: AppColors.primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyles.caption2.copyWith(
            color: context.appColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
