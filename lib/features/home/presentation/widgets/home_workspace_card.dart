import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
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
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final project = item.workspace;
    final projectName = project.projectName.trim().isEmpty
        ? (ar ? 'مشروع بلا عنوان' : 'Untitled Project')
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
              imageUrl: project.coverImageUrl,
              domain: project.domainId,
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
                    '${totalTasks == 0 ? (ar ? 'لا توجد مهام بعد' : 'No tasks yet') : (ar ? '${item.openTasksCount} مفتوحة · ${item.completedTasksCount} مكتملة' : '${item.openTasksCount} open · ${item.completedTasksCount} done')}',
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
                color: semantic.selectedSurface,
                borderRadius: BorderRadius.circular(AppSizes.radiusRound),
              ),
              child: Text(
                ar ? 'فتح' : 'Open',
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: colors.primary,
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
      borderColor: colors.primary.withValues(alpha: 0.22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(23.r)),
            child: Stack(
              children: [
                // Full-bleed project cover image with zero inset frame.
                Positioned.fill(
                  child: ProjectCoverImage(
                    imageUrl: project.coverImageUrl,
                    domain: project.domainId,
                    projectTitle: projectName,
                    enablePreview: false,
                    overlayGradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF170D30).withValues(alpha: 0.38),
                        const Color(0xFF1A1038).withValues(alpha: 0.68),
                        const Color(0xFF120A26).withValues(alpha: 0.92),
                      ],
                      stops: const [0.0, 0.48, 1.0],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44.w,
                            height: 44.w,
                            decoration: BoxDecoration(
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(13.r),
                              border: Border.all(
                                color: AppColors.whiteColor.withValues(
                                  alpha: 0.28,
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
                                          .withValues(alpha: 0.20),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (membersCount > 0) ...[
                        SizedBox(height: 14.h),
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
                              ar
                                  ? '$membersCount أعضاء في الفريق'
                                  : (membersCount == 1
                                        ? '1 team member'
                                        : '$membersCount team members'),
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                color: AppColors.whiteColor.withValues(
                                  alpha: 0.88,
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
                      color: colors.primary,
                    ),
                    SizedBox(width: 7.w),
                    Expanded(
                      child: Text(
                        totalTasks == 0
                            ? (ar
                                  ? 'لا توجد مهام مسندة إليك بعد'
                                  : 'No personal tasks assigned yet')
                            : (ar
                                  ? '${item.openTasksCount} مفتوحة · ${item.completedTasksCount} مكتملة'
                                  : '${item.openTasksCount} open · ${item.completedTasksCount} completed'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          color: colors.onSurface,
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
                          color: semantic.selectedSurface,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusRound,
                          ),
                        ),
                        child: Text(
                          '${(progress * 100).round()}%',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: colors.primary,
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
                    ar
                        ? '${item.overdueTasksCount} مهام متأخرة تحتاج متابعة'
                        : (item.overdueTasksCount == 1
                              ? '1 overdue task needs attention'
                              : '${item.overdueTasksCount} overdue tasks need attention'),
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: semantic.error,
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
                      backgroundColor: semantic.selectedSurface,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                    ),
                  ),
                ],
                SizedBox(height: 14.h),
                WorkspacePrimaryButton(
                  label: ar ? 'افتح مساحة العمل' : 'Open Workspace',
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
