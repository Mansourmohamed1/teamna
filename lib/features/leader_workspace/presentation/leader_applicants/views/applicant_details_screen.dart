import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ApplicantDetailsScreen extends StatefulWidget {
  const ApplicantDetailsScreen({
    super.key,
    required this.application,
    required this.profile,
    required this.onDecision,
  });

  final ProjectApplicationModel application;
  final UserProfileModel? profile;
  final Future<void> Function(bool accepted) onDecision;

  @override
  State<ApplicantDetailsScreen> createState() => _ApplicantDetailsScreenState();
}

class _ApplicantDetailsScreenState extends State<ApplicantDetailsScreen> {
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final application = widget.application;
    final profile = widget.profile;
    final isPending = application.status.trim().toLowerCase() == 'pending';

    final portfolioLinks = application.portfolioLinks
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final githubUrl = profile?.githubUrl.trim() ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Applicant Profile',
          style: WorkspaceTokens.headingStyle(
            context: context,
            fontSize: 18.sp,
          ),
        ),
      ),
      bottomNavigationBar: isPending
          ? SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppDesign.padding,
                  12.h,
                  AppDesign.padding,
                  14.h,
                ),
                decoration: BoxDecoration(
                  color: context.appColors.surface,
                  border: Border(
                    top: BorderSide(color: context.appColors.divider),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: WorkspaceDangerButton(
                        label: 'Reject',
                        icon: Icons.close_rounded,
                        isLoading: _submitting,
                        onPressed: () => _confirm(false),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: WorkspacePrimaryButton(
                        label: 'Accept',
                        icon: Icons.check_rounded,
                        isLoading: _submitting,
                        onPressed: () => _confirm(true),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          8.h,
          AppDesign.padding,
          32.h,
        ),
        children: [
          _ApplicantHero(profile: profile, application: application),
          SizedBox(height: 16.h),
          WorkspaceSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WorkspaceSectionHeader(
                  title: 'Application Details',
                  trailing: WorkspaceStatusBadge.applicationStatus(
                    application.status,
                  ),
                ),
                SizedBox(height: 12.h),
                _DetailRow(
                  icon: Icons.work_outline_rounded,
                  label: 'Role applied for',
                  value: application.roleTitle.trim().isEmpty
                      ? 'Not specified'
                      : application.roleTitle.trim(),
                ),
                if (application.createdAt != null)
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Submitted on',
                    value: WorkspaceTokens.formatShortDate(
                      application.createdAt!,
                    ),
                  ),
                _DetailRow(
                  icon: Icons.schedule_rounded,
                  label: 'Weekly availability',
                  value: application.weeklyHours.trim().isEmpty
                      ? 'Not provided'
                      : '${application.weeklyHours.trim()} / week',
                ),
                _DetailRow(
                  icon: Icons.date_range_outlined,
                  label: 'Available days',
                  value: application.availableDays.isEmpty
                      ? 'Not provided'
                      : application.availableDays.join(', '),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          WorkspaceSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WorkspaceSectionHeader(title: 'Project Pitch'),
                SizedBox(height: 10.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? context.appColors.inputBackground
                        : WorkspaceTokens.softSurfaceTint,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Text(
                    application.pitch.trim().isEmpty
                        ? 'No project-specific pitch was provided.'
                        : application.pitch.trim(),
                    style: WorkspaceTokens.bodyStyle(
                      context: context,
                      color: application.pitch.trim().isEmpty
                          ? context.appColors.mutedText
                          : context.appColors.textPrimary,
                      fontSize: 13.sp,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (profile != null && profile.bio.trim().isNotEmpty) ...[
            SizedBox(height: 14.h),
            WorkspaceSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const WorkspaceSectionHeader(title: 'Professional Summary'),
                  SizedBox(height: 8.h),
                  Text(
                    profile.bio.trim(),
                    style: WorkspaceTokens.bodyStyle(
                      context: context,
                      color: AppColors.lightPrimaryColor,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (profile != null && profile.skills.isNotEmpty) ...[
            SizedBox(height: 14.h),
            WorkspaceSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkspaceSectionHeader(
                    title: 'Skills & Technologies',
                    count: profile.skills.length,
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 7.w,
                    runSpacing: 7.h,
                    children: profile.skills
                        .map((skill) => WorkspaceTagPill(label: skill))
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
          if (githubUrl.isNotEmpty || portfolioLinks.isNotEmpty) ...[
            SizedBox(height: 14.h),
            WorkspaceSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const WorkspaceSectionHeader(title: 'GitHub & Portfolio'),
                  SizedBox(height: 10.h),
                  if (githubUrl.isNotEmpty)
                    _LinkTile(
                      label: 'GitHub Profile',
                      url: githubUrl,
                      onTap: () => _copyLink(githubUrl),
                    ),
                  ...portfolioLinks.map(
                    (link) => Padding(
                      padding: EdgeInsets.only(
                        top: githubUrl.isNotEmpty ? 8.h : 0,
                      ),
                      child: _LinkTile(
                        label: 'Portfolio Link',
                        url: link,
                        onTap: () => _copyLink(link),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (profile == null) ...[
            SizedBox(height: 14.h),
            const WorkspaceEmptyState(
              icon: Icons.person_outline_rounded,
              title: 'Extended Profile Unavailable',
              subtitle: 'Additional profile details could not be loaded. Review the application details above.',
            ),
          ],
        ],
      ),
    );
  }

  void _copyLink(String url) {
    ExternalLinkService.openWithFeedback(context, url);
  }

  Future<void> _confirm(bool accepted) async {
    final proceed = await WorkspaceConfirmationDialog.show(
      context,
      title: accepted ? 'Accept Application?' : 'Reject Application?',
      message: accepted
          ? 'This will add the applicant to the project team if they are not already a member.'
          : 'The applicant will be notified that their application was declined.',
      confirmLabel: accepted ? 'Accept Applicant' : 'Reject Application',
      isDestructive: !accepted,
      icon: accepted
          ? Icons.person_add_alt_1_outlined
          : Icons.person_off_outlined,
    );
    if (!proceed || !mounted) return;
    setState(() => _submitting = true);
    try {
      await widget.onDecision(accepted);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _ApplicantHero extends StatelessWidget {
  const _ApplicantHero({required this.profile, required this.application});

  final UserProfileModel? profile;
  final ProjectApplicationModel application;

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName.trim().isNotEmpty == true
        ? profile!.fullName.trim()
        : 'Applicant';
    final tags = [
      if ((profile?.trackTag ?? '').trim().isNotEmpty) profile!.trackTag.trim(),
      if ((profile?.batchTag ?? '').trim().isNotEmpty) profile!.batchTag.trim(),
      if ((profile?.level ?? '').trim().isNotEmpty) profile!.level.trim(),
    ];

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WorkspaceAvatar(
                name: name,
                initials: profile?.initials,
                photoUrl: profile?.photoUrl,
                size: 68.w,
                isVerified: profile?.isVerified == true,
                backgroundColor: AppColors.whiteColor.withValues(alpha: 0.18),
                foregroundColor: AppColors.whiteColor,
                borderColor: AppColors.whiteColor.withValues(alpha: 0.35),
                borderWidth: 2,
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.headingStyle(
                        context: context,
                        color: AppColors.whiteColor,
                        fontSize: 19.sp,
                      ),
                    ),
                    if ((profile?.roleAndCity ?? '').trim().isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(
                        profile!.roleAndCity.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          color: AppColors.whiteColor.withValues(alpha: 0.85),
                          fontSize: 12.5.sp,
                        ),
                      ),
                    ],
                    SizedBox(height: 8.h),
                    WorkspaceTagPill(
                      label: application.roleTitle.trim().isEmpty
                          ? 'Role Applied'
                          : application.roleTitle.trim(),
                      icon: Icons.work_outline_rounded,
                      color: AppColors.whiteColor,
                      backgroundColor: AppColors.orangeColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tags.isNotEmpty) ...[
            SizedBox(height: 14.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: tags
                  .map(
                    (tag) => WorkspaceTagPill(
                      label: tag,
                      color: AppColors.whiteColor,
                      backgroundColor: AppColors.whiteColor.withValues(
                        alpha: 0.16,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17.sp, color: AppColors.primaryColor),
          SizedBox(width: 9.w),
          Expanded(
            child: Text(
              label,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.5.sp,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: AppColors.textColor,
                fontWeight: FontWeight.w600,
                fontSize: 12.5.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.label,
    required this.url,
    required this.onTap,
  });

  final String label;
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.appColors.inputBackground,
      borderRadius: BorderRadius.circular(13.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
          child: Row(
            children: [
              Icon(
                Icons.link_rounded,
                size: 18.sp,
                color: AppColors.primaryColor,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.primaryColor,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.copy_rounded, size: 16.sp, color: AppColors.greyColor),
            ],
          ),
        ),
      ),
    );
  }
}
