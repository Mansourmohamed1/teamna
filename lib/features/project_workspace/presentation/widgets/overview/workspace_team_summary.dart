import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member_profile.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_overview_summary.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_overview_theme.dart';

class WorkspaceTeamSummary extends StatelessWidget {
  final WorkspaceOverviewSummary summary;
  final VoidCallback onOpenTeam;
  final VoidCallback? onOpenApplications;

  const WorkspaceTeamSummary({
    super.key,
    required this.summary,
    required this.onOpenTeam,
    this.onOpenApplications,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final visibleMembers = summary.members.take(5).toList();
    final overflowCount = math.max(
      0,
      summary.totalMembersCount - visibleMembers.length,
    );

    final memberCountLabel = summary.totalMembersCount == 1
        ? '1 member'
        : '${summary.totalMembersCount} members';

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: WorkspaceOverviewStyle.cardDecoration(context: context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Team Summary',
                  style: TextStyles.body.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5.sp,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: semantic.selectedSurface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Text(
                  memberCountLabel,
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
          SizedBox(height: 12.h),
          if (visibleMembers.isNotEmpty)
            Row(
              children: [
                _AvatarStack(
                  members: visibleMembers,
                  overflowCount: overflowCount,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your role',
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: semantic.textSecondary,
                          fontSize: 11.sp,
                        ),
                      ),
                      Text(
                        summary.currentUserRoleLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: semantic.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            Text(
              'Your role: ${summary.currentUserRoleLabel}',
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: semantic.textSecondary,
              ),
            ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: _TeamActionButton(
                  icon: Icons.groups_outlined,
                  label: 'View Team',
                  isPrimary: true,
                  onTap: onOpenTeam,
                ),
              ),
              if (summary.isLeader && onOpenApplications != null) ...[
                SizedBox(width: 10.w),
                Expanded(
                  child: _TeamActionButton(
                    icon: Icons.inbox_outlined,
                    label: summary.pendingApplicationsCount > 0
                        ? 'Applications (${summary.pendingApplicationsCount})'
                        : 'Applications',
                    isPrimary: false,
                    onTap: onOpenApplications!,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  final List<WorkspaceMemberProfile> members;
  final int overflowCount;

  const _AvatarStack({required this.members, required this.overflowCount});

  static const _fallbackBgColors = [
    Color(0xFFECE4FA),
    Color(0xFFFFE6D1),
    Color(0xFFDCE9FC),
    Color(0xFFD8F1E9),
    Color(0xFFFBEEC8),
  ];

  @override
  Widget build(BuildContext context) {
    final totalSlots = members.length + (overflowCount > 0 ? 1 : 0);
    final avatarSize = 36.w;
    final overlapOffset = 24.w;
    final stackWidth = totalSlots > 0
        ? avatarSize + (totalSlots - 1) * overlapOffset
        : 0.0;

    return SizedBox(
      width: stackWidth,
      height: avatarSize,
      child: Stack(
        children: [
          for (var i = 0; i < members.length; i++)
            PositionedDirectional(
              start: i * overlapOffset,
              child: _MemberAvatarCircle(
                member: members[i],
                size: avatarSize,
                fallbackColor: _fallbackBgColors[i % _fallbackBgColors.length],
              ),
            ),
          if (overflowCount > 0)
            PositionedDirectional(
              start: members.length * overlapOffset,
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.whiteColor, width: 2),
                ),
                child: Center(
                  child: Text(
                    '+$overflowCount',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.whiteColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5.sp,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberAvatarCircle extends StatelessWidget {
  final WorkspaceMemberProfile member;
  final double size;
  final Color fallbackColor;

  const _MemberAvatarCircle({
    required this.member,
    required this.size,
    required this.fallbackColor,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = member.photoUrl?.trim() ?? '';

    return ProfilePhotoPreview(
      photoUrl: photoUrl,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fallbackColor,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.whiteColor, width: 2),
        ),
        child: ClipOval(
          child: photoUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => _InitialsAvatar(
                    initials: member.initials,
                    backgroundColor: fallbackColor,
                  ),
                  errorWidget: (_, _, _) => _InitialsAvatar(
                    initials: member.initials,
                    backgroundColor: fallbackColor,
                  ),
                )
              : _InitialsAvatar(
                  initials: member.initials,
                  backgroundColor: fallbackColor,
                ),
        ),
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initials;
  final Color backgroundColor;

  const _InitialsAvatar({
    required this.initials,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: AppColors.primaryColor,
          fontWeight: FontWeight.w700,
          fontSize: 11.sp,
        ),
      ),
    );
  }
}

class _TeamActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _TeamActionButton({
    required this.icon,
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: isPrimary ? colors.primary : semantic.selectedSurface,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16.sp,
                color: isPrimary ? colors.onPrimary : colors.primary,
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: isPrimary ? colors.onPrimary : colors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
