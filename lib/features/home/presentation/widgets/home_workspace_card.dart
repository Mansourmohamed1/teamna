import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_avatar.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_badges.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_buttons.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeWorkspaceCard extends StatelessWidget {
  const HomeWorkspaceCard({
    super.key,
    required this.item,
    required this.onOpenWorkspace,
    this.isPrimarySpotlight = false,
  });

  final HomeContinueProject item;
  final VoidCallback onOpenWorkspace;
  final bool isPrimarySpotlight;

  @override
  Widget build(BuildContext context) {
    final project = item.workspace;
    final projectName = project.projectName.trim().isEmpty
        ? 'Untitled Project'
        : project.projectName.trim();
    final membersCount = project.members.length;
    final totalTasks = item.totalTasksCount;
    final progress = totalTasks > 0
        ? (item.completedTasksCount / totalTasks).clamp(0.0, 1.0)
        : 0.0;

    final memberAvatars = project.members.values.take(4).map((member) {
      final roleLabel = member.role.trim().isEmpty
          ? 'Member'
          : WorkspaceTokens.formatLabel(member.role);
      return WorkspaceAvatarData(
        name: roleLabel,
        initials: WorkspaceTokens.initialsFor(roleLabel, fallback: 'M'),
      );
    }).toList();

    if (!isPrimarySpotlight) {
      return HomeGlassSurface(
        onTap: onOpenWorkspace,
        radius: 18.r,
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            HomeProjectIdentityAvatar(
              projectName: projectName,
              size: 42.w,
              highlighted: item.isLeader,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    projectName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.cardTitleStyle(
                      context: context,
                      fontSize: 14.5.sp,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    '${WorkspaceTokens.formatLabel(item.userRoleLabel)} · '
                    '${totalTasks == 0 ? 'No tasks yet' : '${item.openTasksCount} open · ${item.completedTasksCount} done'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: AppColors.lightPurpleColor,
                borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              ),
              child: Text(
                'Open',
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: AppColors.primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5.sp,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return HomeGlassSurface(
      onTap: onOpenWorkspace,
      radius: 24.r,
      padding: EdgeInsets.zero,
      borderColor: AppColors.primaryColor.withValues(alpha: 0.22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(23.r)),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryColor,
                  Color(0xFF422686),
                  Color(0xFF2D1B55),
                ],
              ),
            ),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: -26.h,
                  end: -20.w,
                  child: HomeAmbientDecoration(
                    size: 96.w,
                    color: AppColors.purple500,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44.w,
                          height: 44.w,
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(13.r),
                            border: Border.all(
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.25,
                              ),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            WorkspaceTokens.initialsFor(
                              projectName,
                              fallback: 'P',
                            ),
                            style: TextStyles.body.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 15.sp,
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                projectName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles.title2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.whiteColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16.5.sp,
                                ),
                              ),
                              SizedBox(height: 5.h),
                              Wrap(
                                spacing: 6.w,
                                runSpacing: 4.h,
                                children: [
                                  WorkspaceTagPill(
                                    label: WorkspaceTokens.formatLabel(
                                      item.userRoleLabel,
                                    ),
                                    icon: item.isLeader
                                        ? Icons.workspace_premium_outlined
                                        : Icons.code_rounded,
                                    color: AppColors.whiteColor,
                                    backgroundColor: AppColors.whiteColor
                                        .withValues(alpha: 0.16),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (membersCount > 0) ...[
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          if (memberAvatars.isNotEmpty)
                            WorkspaceAvatarStack(
                              avatars: memberAvatars,
                              maxVisible: 4,
                              avatarSize: 24.w,
                            ),
                          if (memberAvatars.isNotEmpty) SizedBox(width: 8.w),
                          Text(
                            membersCount == 1
                                ? '1 team member'
                                : '$membersCount team members',
                            style: WorkspaceTokens.captionStyle(
                              context: context,
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.85,
                              ),
                              fontWeight: FontWeight.w500,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.checklist_rounded,
                      size: 16.sp,
                      color: AppColors.primaryColor,
                    ),
                    SizedBox(width: 7.w),
                    Expanded(
                      child: Text(
                        totalTasks == 0
                            ? 'No personal tasks assigned yet'
                            : '${item.openTasksCount} open · ${item.completedTasksCount} completed',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5.sp,
                        ),
                      ),
                    ),
                    if (totalTasks > 0)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.5.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightPurpleColor,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusRound,
                          ),
                        ),
                        child: Text(
                          '${(progress * 100).round()}%',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.sp,
                          ),
                        ),
                      ),
                  ],
                ),
                if (item.overdueTasksCount > 0) ...[
                  SizedBox(height: 5.h),
                  Text(
                    item.overdueTasksCount == 1
                        ? '1 overdue task needs attention'
                        : '${item.overdueTasksCount} overdue tasks need attention',
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: HomeDesignTokens.redText,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.sp,
                    ),
                  ),
                ],
                if (totalTasks > 0) ...[
                  SizedBox(height: 10.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7.h,
                      backgroundColor: AppColors.lightPurpleColor,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: 14.h),
                WorkspacePrimaryButton(
                  label: 'Open Workspace',
                  icon: Icons.arrow_forward_rounded,
                  compact: true,
                  onPressed: onOpenWorkspace,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
