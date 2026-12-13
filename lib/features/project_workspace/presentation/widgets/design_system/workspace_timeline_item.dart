import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceTimelineItem extends StatelessWidget {
  const WorkspaceTimelineItem({
    super.key,
    required this.title,
    this.subtitle,
    this.meta,
    this.icon = Icons.circle,
    this.color = AppColors.primaryColor,
    this.isLast = false,
  });

  final String title;
  final String? subtitle;
  final String? meta;
  final IconData icon;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30.w,
            child: Column(
              children: [
                Container(
                  width: 28.w,
                  height: 28.w,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9.r),
                  ),
                  child: Icon(icon, size: 14.sp, color: color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: EdgeInsets.symmetric(vertical: 4.h),
                      color: AppColors.bordercl,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: WorkspaceTokens.cardTitleStyle(
                      context: context,
                      fontSize: 13.sp,
                    ),
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      subtitle!,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.lightPrimaryColor,
                        fontSize: 12.sp,
                      ),
                    ),
                  ],
                  if (meta != null && meta!.trim().isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      meta!,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
