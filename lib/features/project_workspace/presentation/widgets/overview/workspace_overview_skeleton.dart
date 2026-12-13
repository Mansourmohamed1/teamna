import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';

class WorkspaceOverviewSkeleton extends StatelessWidget {
  const WorkspaceOverviewSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: AppTheme.shimmerEffect(context),
      containersColor: context.appColors.card,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          12.h,
          AppDesign.padding,
          28.h,
        ),
        children: [
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusXxl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44.w,
                      height: 44.w,
                      decoration: BoxDecoration(
                        color: AppColors.whiteColor.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    const Spacer(),
                    const Flexible(
                      child: Text(
                        'Published · Leader',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                const Text('Project Workspace Title'),
                SizedBox(height: 8.h),
                const Text(
                  'Short project description placeholder across two lines.',
                ),
                SizedBox(height: 14.h),
                const Text('Mobile · 8w · Flutter'),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
            child: Row(
              children: [
                CircleAvatar(radius: 38.r),
                SizedBox(width: 18.w),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Completed tasks'),
                      SizedBox(height: 8),
                      Text('Remaining tasks'),
                      SizedBox(height: 8),
                      Text('Total active tasks'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(child: _StatSkeletonCard()),
              SizedBox(width: 10.w),
              Expanded(child: _StatSkeletonCard()),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(child: _StatSkeletonCard()),
              SizedBox(width: 10.w),
              Expanded(child: _StatSkeletonCard()),
            ],
          ),
          SizedBox(height: 16.h),
          Container(
            padding: EdgeInsets.all(18.w),
            decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Team Summary · 4 members'),
                SizedBox(height: 14),
                Text('Team avatars and role info'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatSkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text('00'), SizedBox(height: 10), Text('Task Status')],
      ),
    );
  }
}
