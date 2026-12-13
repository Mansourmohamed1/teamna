import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ProfileHeroSection extends StatelessWidget {
  const ProfileHeroSection({
    super.key,
    required this.profile,
    this.subtitleOverride,
    this.trailingAction,
  });

  final UserProfileModel profile;
  final String? subtitleOverride;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final name = profile.fullName.trim().isEmpty
        ? 'Developer'
        : profile.fullName.trim();
    final subtitle = (subtitleOverride ?? profile.roleAndCity).trim();
    final photoUrl = profile.photoUrl?.trim() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: AppColors.primaryColor.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(18.w, 18.h, 16.w, 16.h),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryColor,
                  AppColors.purple500,
                ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _ProfileAvatar(
                  photoUrl: photoUrl,
                  initials: profile.initials.isEmpty ? 'U' : profile.initials,
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.whiteColor,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (profile.isVerified) ...[
                            SizedBox(width: 6.w),
                            Icon(
                              Icons.verified_rounded,
                              size: 18.sp,
                              color: AppColors.lightGreenColor,
                            ),
                          ],
                        ],
                      ),
                      if (subtitle.isNotEmpty) ...[
                        SizedBox(height: 4.h),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12.5.sp,
                            color: AppColors.whiteColor.withValues(alpha: 0.88),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingAction != null) ...[
                  SizedBox(width: 8.w),
                  trailingAction!,
                ],
              ],
            ),
          ),
          if (profile.isVerified ||
              profile.lookingForProjects ||
              profile.initiative.trim().isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
              child: Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  if (profile.isVerified)
                    const WorkspaceStatusBadge(
                      label: 'Verified',
                      color: AppColors.greenColor,
                      backgroundColor: AppColors.lightGreenColor,
                      icon: Icons.verified_user_outlined,
                    ),
                  if (profile.lookingForProjects)
                    const WorkspaceStatusBadge(
                      label: 'Open to projects',
                      color: AppColors.primaryColor,
                      backgroundColor: AppColors.lightPurpleColor,
                      icon: Icons.bolt_rounded,
                    ),
                  if (profile.initiative.trim().isNotEmpty)
                    WorkspaceStatusBadge(
                      label: profile.initiative.trim(),
                      color: AppColors.textColor,
                      backgroundColor: AppColors.accentColor,
                      icon: Icons.school_outlined,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.photoUrl,
    required this.initials,
  });

  final String photoUrl;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(2.5.w),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.whiteColor.withValues(alpha: 0.85),
          width: 2,
        ),
      ),
      child: photoUrl.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: photoUrl,
                width: 60.w,
                height: 60.w,
                fit: BoxFit.cover,
                placeholder: (_, _) => _InitialsFallback(initials: initials),
                errorWidget: (_, _, _) => _InitialsFallback(initials: initials),
              ),
            )
          : _InitialsFallback(initials: initials),
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60.w,
      height: 60.w,
      decoration: const BoxDecoration(
        color: AppColors.lightPurpleColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryColor,
        ),
      ),
    );
  }
}
