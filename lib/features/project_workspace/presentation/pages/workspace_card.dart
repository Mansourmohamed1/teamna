import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class WorkspaceCard extends StatelessWidget {
  const WorkspaceCard({
    super.key,
    required this.project,
    required this.currentUserId,
    required this.onTap,
    required this.onMorePressed,
    this.memberProfiles = const {},
    this.taskStats,
  });

  final ProjectWorkspaceModel project;
  final String currentUserId;
  final VoidCallback onTap;
  final VoidCallback onMorePressed;
  final Map<String, UserProfileModel> memberProfiles;
  final WorkspaceProjectTaskStats? taskStats;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final currentMember = project.members[currentUserId];
    final isPrimaryLeader = project.createdByUserId == currentUserId;
    final isLeader =
        isPrimaryLeader ||
        currentMember?.role == 'leader' ||
        currentMember?.leadershipRole == 'leader';
    final isCoLeader = currentMember?.leadershipRole == 'coLeader';

    final roleLabel = isLeader
        ? (isArabic ? 'قائد' : 'Leader')
        : isCoLeader
        ? (isArabic ? 'قائد مشارك' : 'Co-leader')
        : (currentMember?.role.trim().isNotEmpty == true
              ? WorkspaceTokens.formatLabel(currentMember!.role)
              : (isArabic ? 'عضو' : 'Member'));

    final projectName = project.projectName.trim().isEmpty
        ? (isArabic ? 'مشروع بلا عنوان' : 'Untitled Project')
        : project.projectName.trim();
    final domainLabel = WorkspaceTokens.formatLabel(project.domainId);
    final description = project.problemStatement.trim();

    final membersCount = project.members.length;
    final avatars = project.members.values.map((member) {
      final profile = memberProfiles[member.userId];
      final name = (profile?.fullName.trim().isNotEmpty == true)
          ? profile!.fullName.trim()
          : (member.role.trim().isNotEmpty
                ? WorkspaceTokens.formatLabel(member.role)
                : 'Member');
      return WorkspaceAvatarData(
        name: name,
        initials: profile?.initials,
        photoUrl: profile?.photoUrl,
      );
    }).toList();

    final hasTaskData = taskStats != null && taskStats!.totalActiveTasks > 0;
    final taskRatio = hasTaskData ? taskStats!.progress.clamp(0.0, 1.0) : 0.0;
    final taskPct = (taskRatio * 100).round();

    final compact = MediaQuery.sizeOf(context).width < 360;
    final domainVisual = ProjectImageResolver.domainVisual(project.domainId);
    final statusLabel = project.status.trim().isNotEmpty
        ? _statusLabel(project.status, isArabic)
        : '';

    return WorkspaceSurface(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
            child: SizedBox(
              height: compact ? 116.h : 132.h,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProjectCoverImage(
                    imageUrl: project.coverImageUrl,
                    domain: project.domainId,
                    projectTitle: projectName,
                    fit: BoxFit.cover,
                    overlayGradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 10.h,
                    left: 12.w,
                    right: 12.w,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (domainLabel.isNotEmpty)
                          Flexible(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Text(
                                  domainLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles.caption.copyWith(
                                    fontFamily: AppFonts.Poppins,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        Flexible(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: WorkspaceStatusBadge(
                              label: roleLabel,
                              color: isLeader
                                  ? AppColors.primaryColor
                                  : isCoLeader
                                  ? AppColors.orangeColor
                                  : domainVisual.accentColor,
                              backgroundColor: isDark
                                  ? semantic.selectedSurface
                                  : Colors.white.withValues(alpha: 0.92),
                              compact: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 14.w : 18.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        projectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.cardTitleStyle(
                          context: context,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                    if (statusLabel.isNotEmpty) ...[
                      SizedBox(width: 8.w),
                      WorkspaceTagPill(
                        label: statusLabel,
                        color: WorkspaceTokens.slateText,
                        backgroundColor: WorkspaceTokens.softSlate,
                      ),
                    ],
                  ],
                ),
                if (description.isNotEmpty) ...[
                  SizedBox(height: 12.h),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12.5.sp,
                    ).copyWith(height: 1.45),
                  ),
                ],
                SizedBox(height: 14.h),
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: isDark
                        ? semantic.selectedSurface
                        : WorkspaceTokens.softSurfaceTint,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: isDark
                          ? semantic.border
                          : AppColors.primaryColor.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.task_alt_rounded,
                            size: 14.sp,
                            color: isDark
                                ? semantic.selected
                                : AppColors.primaryColor,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              hasTaskData
                                  ? isArabic
                                        ? 'اكتملت ${taskStats!.completedTasks} من ${taskStats!.totalActiveTasks} مهمة'
                                        : '${taskStats!.completedTasks} of ${taskStats!.totalActiveTasks} tasks done'
                                  : isArabic
                                  ? 'لا توجد مهام نشطة بعد'
                                  : 'No active tasks yet',
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5.sp,
                              ),
                            ),
                          ),
                          if (hasTaskData)
                            Text(
                              '$taskPct%',
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                color: taskPct == 100
                                    ? (isDark
                                          ? semantic.success
                                          : AppColors.greenColor)
                                    : (isDark
                                          ? semantic.selected
                                          : AppColors.primaryColor),
                                fontWeight: FontWeight.w700,
                                fontSize: 12.sp,
                              ),
                            ),
                        ],
                      ),
                      if (hasTaskData) ...[
                        SizedBox(height: 7.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            WorkspaceTokens.pillRadius,
                          ),
                          child: LinearProgressIndicator(
                            value: taskRatio,
                            minHeight: 6.h,
                            backgroundColor: isDark
                                ? semantic.selectedSurface
                                : AppColors.lightPurpleColor,
                            valueColor: AlwaysStoppedAnimation(
                              taskPct == 100
                                  ? (isDark
                                        ? semantic.success
                                        : AppColors.greenColor)
                                  : (isDark
                                        ? semantic.selected
                                        : AppColors.primaryColor),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                Row(
                  children: [
                    if (avatars.isNotEmpty) ...[
                      WorkspaceAvatarStack(
                        avatars: avatars,
                        maxVisible: 4,
                        avatarSize: 28.w,
                      ),
                      SizedBox(width: 8.w),
                    ],
                    Expanded(
                      child: Wrap(
                        spacing: 10.w,
                        runSpacing: 4.h,
                        children: [
                          _MetaChip(
                            icon: Icons.groups_outlined,
                            label: isArabic
                                ? '$membersCount ${membersCount == 1 ? 'عضو' : 'أعضاء'}'
                                : '$membersCount ${membersCount == 1 ? 'member' : 'members'}',
                          ),
                          if (project.commitment.weeklyHours > 0)
                            _MetaChip(
                              icon: Icons.schedule_rounded,
                              label: isArabic
                                  ? '${project.commitment.weeklyHours} س/أسبوع'
                                  : '${project.commitment.weeklyHours}h/w',
                            ),
                          if (project.totalOpenSeats > 0)
                            _MetaChip(
                              icon: Icons.event_seat_outlined,
                              label: isArabic
                                  ? '${project.totalOpenSeats} مقاعد متاحة'
                                  : '${project.totalOpenSeats} open',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                Divider(height: 1, color: semantic.divider),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Tooltip(
                      message: isArabic
                          ? 'انتقل مباشرة إلى لوحة المهام'
                          : 'Quick jump to Task Board',
                      child: Material(
                        color: isDark
                            ? semantic.selectedSurface
                            : AppColors.lightPurpleColor,
                        borderRadius: BorderRadius.circular(12.r),
                        child: InkWell(
                          onTap: onMorePressed,
                          borderRadius: BorderRadius.circular(12.r),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 11.w,
                              vertical: 9.h,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.view_kanban_outlined,
                                  size: 15.sp,
                                  color: AppColors.primaryColor,
                                ),
                                SizedBox(width: 5.w),
                                Text(
                                  isArabic ? 'المهام' : 'Tasks',
                                  style: WorkspaceTokens.captionStyle(
                                    context: context,
                                    color: AppColors.primaryColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.sp,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: WorkspacePrimaryButton(
                          label: isArabic
                              ? 'افتح مساحة العمل'
                              : 'Open Workspace',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: onTap,
                          compact: true,
                          fullWidth: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status, bool isArabic) {
    if (!isArabic) return WorkspaceTokens.formatLabel(status);
    return switch (status.trim().toLowerCase()) {
      'published' => 'منشور',
      'draft' => 'مسودة',
      'completed' => 'مكتمل',
      'archived' => 'مؤرشف',
      'paused' => 'متوقف مؤقتًا',
      'active' => 'نشط',
      _ => WorkspaceTokens.formatLabel(status),
    };
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13.5.sp,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        SizedBox(width: 4.w),
        Text(
          label,
          style: WorkspaceTokens.captionStyle(
            context: context,
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: 11.5.sp,
          ),
        ),
      ],
    );
  }
}
