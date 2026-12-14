import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ApplicantCard extends StatelessWidget {
  const ApplicantCard({
    super.key,
    required this.applicant,
    required this.userProfile,
    required this.onReject,
    required this.onAccept,
    this.onTap,
    this.isProcessing = false,
  });

  final ProjectApplicationModel applicant;
  final UserProfileModel? userProfile;
  final VoidCallback onReject;
  final VoidCallback onAccept;
  final VoidCallback? onTap;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = userProfile?.fullName.trim().isNotEmpty == true
        ? userProfile!.fullName.trim()
        : 'Applicant';
    final subtitle = [
      if ((userProfile?.roleAndCity ?? '').trim().isNotEmpty)
        userProfile!.roleAndCity.trim(),
      if ((userProfile?.trackTag ?? '').trim().isNotEmpty)
        userProfile!.trackTag.trim(),
    ].join(' · ');

    final skills = userProfile?.skills ?? const <String>[];
    final hasLinks =
        applicant.portfolioLinks.any((l) => l.trim().isNotEmpty) ||
        (userProfile?.githubUrl.trim().isNotEmpty == true);
    final isPending = applicant.status.trim().toLowerCase() == 'pending';

    return WorkspaceSurface(
      onTap: onTap,
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WorkspaceAvatar(
                name: name,
                initials: userProfile?.initials,
                photoUrl: userProfile?.photoUrl,
                size: 46.w,
                isVerified: userProfile?.isVerified == true,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.cardTitleStyle(
                        context: context,
                        fontSize: 15.sp,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          fontSize: 11.5.sp,
                        ),
                      ),
                    ],
                    SizedBox(height: 6.h),
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        if (applicant.roleTitle.trim().isNotEmpty)
                          WorkspaceTagPill(
                            label: applicant.roleTitle.trim(),
                            icon: Icons.work_outline_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              WorkspaceStatusBadge.applicationStatus(applicant.status),
            ],
          ),
          if (applicant.pitch.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: isDark
                    ? semantic.inputBackground
                    : WorkspaceTokens.softSurfaceTint,
                borderRadius: BorderRadius.circular(13.r),
                border: Border.all(
                  color: isDark
                      ? semantic.border
                      : AppColors.primaryColor.withValues(alpha: 0.06),
                ),
              ),
              child: Text(
                applicant.pitch.trim(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: semantic.textSecondary,
                  fontSize: 12.sp,
                ).copyWith(height: 1.45),
              ),
            ),
          ],
          if (skills.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                ...skills
                    .take(3)
                    .map(
                      (skill) => WorkspaceTagPill(
                        label: skill,
                        color: isDark
                            ? semantic.textSecondary
                            : WorkspaceTokens.slateText,
                        backgroundColor: isDark
                            ? semantic.selectedSurface
                            : WorkspaceTokens.softSlate,
                      ),
                    ),
                if (skills.length > 3)
                  WorkspaceTagPill(
                    label: '+${skills.length - 3}',
                    color: isDark
                        ? semantic.textSecondary
                        : WorkspaceTokens.slateText,
                    backgroundColor: isDark
                        ? semantic.selectedSurface
                        : WorkspaceTokens.softSlate,
                  ),
              ],
            ),
          ],
          SizedBox(height: 12.h),
          Wrap(
            spacing: 12.w,
            runSpacing: 6.h,
            children: [
              if (applicant.createdAt != null)
                _MetaInfo(
                  icon: Icons.calendar_today_outlined,
                  label:
                      'Applied ${WorkspaceTokens.formatShortDate(applicant.createdAt!)}',
                ),
              if (applicant.weeklyHours.trim().isNotEmpty)
                _MetaInfo(
                  icon: Icons.schedule_rounded,
                  label: '${applicant.weeklyHours.trim()} / week',
                ),
              if (hasLinks)
                const _MetaInfo(
                  icon: Icons.link_rounded,
                  label: 'Portfolio attached',
                  highlight: true,
                ),
            ],
          ),
          if (isPending) ...[
            SizedBox(height: 14.h),
            Divider(height: 1, color: semantic.divider),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: WorkspaceDangerButton(
                    label: 'Reject',
                    compact: true,
                    isLoading: isProcessing,
                    onPressed: isProcessing ? null : onReject,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: WorkspacePrimaryButton(
                    label: 'Accept',
                    compact: true,
                    isLoading: isProcessing,
                    onPressed: isProcessing ? null : onAccept,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaInfo extends StatelessWidget {
  const _MetaInfo({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final color = highlight ? AppColors.primaryColor : AppColors.greyColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5.sp, color: color),
        SizedBox(width: 4.w),
        Text(
          label,
          style: WorkspaceTokens.captionStyle(
            context: context,
            color: color,
            fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
            fontSize: 11.5.sp,
          ),
        ),
      ],
    );
  }
}
