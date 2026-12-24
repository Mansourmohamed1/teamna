import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';

/// Compact pill displaying a project's domain with consistent color & icon.
class ProjectDomainBadge extends StatelessWidget {
  const ProjectDomainBadge({
    super.key,
    required this.domain,
    this.frosted = false,
    this.compact = false,
  });

  final String domain;
  final bool frosted;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final visual = ProjectImageResolver.domainVisual(domain);
    final bg = frosted
        ? AppColors.blackColor2.withValues(alpha: 0.54)
        : visual.tintColor;
    final fg = frosted ? AppColors.whiteColor : visual.accentColor;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9.w : 11.w,
        vertical: compact ? 4.h : 5.h,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
        border: frosted
            ? Border.all(color: AppColors.whiteColor.withValues(alpha: 0.28))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(visual.icon, size: compact ? 11.5.sp : 13.sp, color: fg),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              visual.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: fg,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 10.5.sp : 11.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Semantic pill showing project availability/status (Open, Closed, Draft, etc.).
class ProjectStatusBadge extends StatelessWidget {
  const ProjectStatusBadge({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
  });

  factory ProjectStatusBadge.openSeats(int openSeats) {
    final label = openSeats == 1 ? '1 seat open' : '$openSeats seats open';
    return ProjectStatusBadge(
      label: label,
      foregroundColor: AppColors.whiteColor,
      backgroundColor: AppColors.orangeColor,
      icon: Icons.person_add_alt_1_rounded,
    );
  }

  factory ProjectStatusBadge.closed() {
    return ProjectStatusBadge(
      label: 'Closed',
      foregroundColor: AppColors.greyColor,
      backgroundColor: AppColors.accentColor,
      icon: Icons.lock_outline_rounded,
    );
  }

  factory ProjectStatusBadge.status(
    String rawStatus, {
    bool isAccepting = true,
  }) {
    final normalized = rawStatus.trim().toLowerCase();
    if ((normalized == 'published' || normalized == 'active') && isAccepting) {
      return ProjectStatusBadge(
        label: 'Active · Recruiting',
        foregroundColor: AppColors.greenColor,
        backgroundColor: AppColors.lightGreenColor,
        icon: Icons.bolt_rounded,
      );
    }
    if (normalized == 'draft') {
      return ProjectStatusBadge(
        label: 'Draft',
        foregroundColor: AppColors.orangeColor,
        backgroundColor: AppColors.yellowColor,
        icon: Icons.edit_note_rounded,
      );
    }
    return ProjectStatusBadge.closed();
  }

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.5.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.sp, color: foregroundColor),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: foregroundColor,
                fontWeight: FontWeight.w700,
                fontSize: 10.5.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable technology/skill chip list with optional overflow counter chip.
class ProjectTechnologyChips extends StatelessWidget {
  const ProjectTechnologyChips({
    super.key,
    required this.technologies,
    this.maxVisible = 4,
    this.darkSurface = false,
  });

  final List<String> technologies;
  final int maxVisible;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final clean = technologies
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (clean.isEmpty) return const SizedBox.shrink();

    final visible = clean.take(maxVisible).toList();
    final remaining = clean.length - visible.length;

    return Wrap(
      spacing: 6.w,
      runSpacing: 6.h,
      children: [
        ...visible.map(
          (tech) => Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.5.h),
            decoration: BoxDecoration(
              color: darkSurface
                  ? AppColors.whiteColor.withValues(alpha: 0.16)
                  : AppColors.lightPurpleColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              border: Border.all(
                color: darkSurface
                    ? AppColors.whiteColor.withValues(alpha: 0.18)
                    : AppColors.primaryColor.withValues(alpha: 0.12),
              ),
            ),
            child: Text(
              tech,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: darkSurface
                    ? AppColors.whiteColor
                    : AppColors.primaryColor,
                fontWeight: FontWeight.w500,
                fontSize: 10.5.sp,
              ),
            ),
          ),
        ),
        if (remaining > 0)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.5.h),
            decoration: BoxDecoration(
              color: darkSurface
                  ? AppColors.whiteColor.withValues(alpha: 0.12)
                  : AppColors.accentColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
            child: Text(
              '+$remaining',
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: darkSurface
                    ? AppColors.whiteColor
                    : AppColors.lightPrimaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 10.5.sp,
              ),
            ),
          ),
      ],
    );
  }
}

/// Compact metadata strip showing open roles/team count & weekly commitment.
class ProjectMetadataRow extends StatelessWidget {
  const ProjectMetadataRow({
    super.key,
    required this.membersCount,
    required this.totalMembers,
    required this.commitment,
    this.openPositionsCount,
  });

  final int membersCount;
  final int totalMembers;
  final String commitment;
  final int? openPositionsCount;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12.w,
      runSpacing: 4.h,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _MetadataChip(
          icon: Icons.group_outlined,
          label: '$membersCount/$totalMembers members',
        ),
        if (openPositionsCount != null)
          _MetadataChip(
            icon: Icons.work_outline_rounded,
            label: openPositionsCount == 1
                ? '1 open role'
                : '$openPositionsCount open roles',
          ),
        if (commitment.trim().isNotEmpty)
          _MetadataChip(icon: Icons.schedule_rounded, label: commitment.trim()),
      ],
    );
  }
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5.sp, color: AppColors.lightPrimaryColor),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: AppColors.greyColor,
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Primary project CTA button supporting loading/disabled states & custom icon.
class PrimaryProjectActionButton extends StatelessWidget {
  const PrimaryProjectActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.backgroundColor,
    this.foregroundColor,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.primaryColor;
    final fg = foregroundColor ?? AppColors.whiteColor;
    final enabled = !isLoading && onPressed != null;

    return SizedBox(
      width: double.infinity,
      height: height ?? 50.h,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.45),
          disabledForegroundColor: fg.withValues(alpha: 0.85),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: const AppLoadingIndicator(),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18.sp),
                    SizedBox(width: 8.w),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.body.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: fg,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5.sp,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Shared empty state wrapper tailored for project discovery & details.
class ProjectEmptyState extends StatelessWidget {
  const ProjectEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.explore_off_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return WorkspaceEmptyState(
      icon: icon,
      iconColor: AppColors.primaryColor,
      title: title,
      subtitle: subtitle,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

/// Shared error state wrapper with retry action for project flows.
class ProjectErrorState extends StatelessWidget {
  const ProjectErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return WorkspaceErrorState(
      title: title,
      message: message,
      onRetry: onRetry,
    );
  }
}

/// Shimmer-style loading skeleton for project card lists & detail pages.
class ProjectLoadingSkeleton extends StatelessWidget {
  const ProjectLoadingSkeleton({
    super.key,
    this.itemCount = 3,
    this.isDetail = false,
  });

  final int itemCount;
  final bool isDetail;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: AppTheme.shimmerEffect(context),
      containersColor: context.appColors.card,
      child: isDetail
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 210.h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                ),
                SizedBox(height: 16.h),
                Container(
                  height: 24.h,
                  width: 210.w,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                SizedBox(height: 10.h),
                Container(
                  height: 64.h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                SizedBox(height: 14.h),
                Container(
                  height: 92.h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(18.r),
                  ),
                ),
              ],
            )
          : Column(
              children: List.generate(
                itemCount,
                (index) => Padding(
                  padding: EdgeInsets.only(bottom: 14.h),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(22.r),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 130.h,
                          color: Theme.of(context).colorScheme.onSurface
                              .withValues(alpha: 0.06),
                        ),
                        Padding(
                          padding: EdgeInsets.all(14.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 18.h,
                                width: 170.w,
                                color: AppColors.accentColor,
                              ),
                              SizedBox(height: 8.h),
                              Container(
                                height: 32.h,
                                width: double.infinity,
                                color: AppColors.accentColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
