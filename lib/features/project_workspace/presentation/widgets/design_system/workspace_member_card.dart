import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_avatar.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_badges.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_surface.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceMemberCard extends StatelessWidget {
  const WorkspaceMemberCard({
    super.key,
    required this.member,
    required this.onTap,
    this.isCurrentUser = false,
    this.trailing,
  });

  final ProjectMemberProfile member;
  final VoidCallback onTap;
  final bool isCurrentUser;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final profile = member.profile;
    final skills = profile?.skills ?? const <String>[];
    final leadershipLabel = member.isLeader
        ? 'Leader'
        : member.isCoLeader
        ? 'Co-leader'
        : null;
    final roleTitle = WorkspaceTokens.formatLabel(member.membership.role);

    return WorkspaceSurface(
      onTap: onTap,
      padding: EdgeInsets.all(14.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceAvatar(
            name: member.displayName,
            initials: profile?.initials,
            photoUrl: profile?.photoUrl,
            size: 46.w,
            isVerified: profile?.isVerified == true,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.cardTitleStyle(
                          context: context,
                          fontSize: 14.5.sp,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      SizedBox(width: 6.w),
                      const WorkspaceTagPill(
                        label: 'You',
                        color: AppColors.greenColor,
                        backgroundColor: null,
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  member.subtitle.isEmpty ? 'Project member' : member.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    if (leadershipLabel != null)
                      WorkspaceStatusBadge(
                        label: leadershipLabel,
                        color: member.isLeader
                            ? AppColors.orangeColor
                            : AppColors.primaryColor,
                        backgroundColor: member.isLeader
                            ? WorkspaceTokens.softOrange
                            : AppColors.lightPurpleColor,
                        icon: member.isLeader
                            ? Icons.workspace_premium_rounded
                            : Icons.verified_user_outlined,
                        compact: true,
                      ),
                    if (roleTitle.isNotEmpty &&
                        roleTitle.toLowerCase() != 'leader')
                      WorkspaceTagPill(label: roleTitle),
                    ...skills
                        .take(2)
                        .map(
                          (skill) => WorkspaceTagPill(
                            label: skill,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? context.appColors.textSecondary
                                : WorkspaceTokens.slateText,
                          ),
                        ),
                    if (skills.length > 2)
                      WorkspaceTagPill(
                        label: '+${skills.length - 2}',
                        color: Theme.of(context).brightness == Brightness.dark
                            ? context.appColors.textSecondary
                            : WorkspaceTokens.slateText,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else
            Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 20.sp,
                color: AppColors.blurcl,
              ),
            ),
        ],
      ),
    );
  }
}
