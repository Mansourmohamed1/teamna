import 'package:flutter/material.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class WorkspacePill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const WorkspacePill(this.text, this.background, this.foreground, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyles.caption2.copyWith(
        color: foreground,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class WorkspaceTinyAvatar extends StatelessWidget {
  final String initials;
  final Color color;
  final double size;

  const WorkspaceTinyAvatar(
    this.initials,
    this.color, {
    super.key,
    this.size = 23,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size),
    child: Image.asset(
      AppAssets.girlImage,
      width: size,
      height: size,
      fit: BoxFit.cover,
    ),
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

  const WorkspaceEmptyState(this.title, this.subtitle, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, color: AppColors.blurcl, size: 30),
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
          style: TextStyles.caption2.copyWith(color: AppColors.greyColor),
        ),
      ],
    ),
  );
}
