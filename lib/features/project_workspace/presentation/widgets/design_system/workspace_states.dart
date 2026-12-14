import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_buttons.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_surface.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceEmptyState extends StatelessWidget {
  const WorkspaceEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.inbox_outlined,
    this.iconColor,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color? iconColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tint = iconColor ?? AppColors.primaryColor;
    return WorkspaceSurface(
      padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 28.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54.w,
            height: 54.w,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(icon, color: tint, size: 26.sp),
          ),
          SizedBox(height: 14.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: WorkspaceTokens.cardTitleStyle(
              context: context,
              fontSize: 15.5.sp,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: WorkspaceTokens.captionStyle(
              context: context,
              fontSize: 12.sp,
            ).copyWith(height: 1.45),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 16.h),
            WorkspacePrimaryButton(
              label: actionLabel!,
              onPressed: onAction,
              compact: true,
              fullWidth: false,
            ),
          ],
        ],
      ),
    );
  }
}

class WorkspaceErrorState extends StatelessWidget {
  const WorkspaceErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try Again',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 26.h),
      borderColor: AppColors.redColor.withValues(alpha: 0.2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54.w,
            height: 54.w,
            decoration: BoxDecoration(
              color: AppColors.lighRedColor,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(
              Icons.cloud_off_rounded,
              color: AppColors.redColor,
              size: 26.sp,
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: WorkspaceTokens.cardTitleStyle(
              context: context,
              fontSize: 15.5.sp,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: WorkspaceTokens.captionStyle(
              context: context,
              fontSize: 12.sp,
            ).copyWith(height: 1.45),
          ),
          if (onRetry != null) ...[
            SizedBox(height: 16.h),
            WorkspacePrimaryButton(
              label: retryLabel,
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
              compact: true,
              fullWidth: false,
            ),
          ],
        ],
      ),
    );
  }
}

class WorkspaceLoadingSkeleton extends StatelessWidget {
  const WorkspaceLoadingSkeleton({
    super.key,
    this.itemCount = 3,
    this.showAvatar = true,
    this.showFooterChips = true,
    this.padding,
  });

  final int itemCount;
  final bool showAvatar;
  final bool showFooterChips;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: AppTheme.shimmerEffect(context),
      containersColor: context.appColors.card,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding ?? EdgeInsets.zero,
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(height: 12.h),
        itemBuilder: (_, _) => WorkspaceSurface(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (showAvatar) ...[
                    CircleAvatar(radius: 21.r),
                    SizedBox(width: 12.w),
                  ],
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Workspace Title Placeholder'),
                        SizedBox(height: 6),
                        Text('Secondary metadata line'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Status'),
                ],
              ),
              SizedBox(height: 14.h),
              const Text(
                'Descriptive content line summarizing real project progress.',
              ),
              if (showFooterChips) ...[
                SizedBox(height: 14.h),
                const Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [Text('Tag One'), Text('Tag Two'), Text('Action')],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
