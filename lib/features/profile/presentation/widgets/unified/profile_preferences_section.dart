import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ProfilePreferencesSection extends StatelessWidget {
  const ProfilePreferencesSection({super.key, required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final hasAvailability = profile.availability.trim().isNotEmpty;
    final hasHours = profile.weeklyHours != null && profile.weeklyHours! > 0;
    final hasWorkMode = profile.workMode.trim().isNotEmpty;

    if (!hasAvailability && !hasHours && !hasWorkMode) {
      return const SizedBox.shrink();
    }

    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkspaceSectionHeader(title: 'Availability & Preferences'),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              if (hasAvailability)
                _PreferenceChip(
                  icon: Icons.event_available_outlined,
                  label: profile.availability.trim(),
                ),
              if (hasHours)
                _PreferenceChip(
                  icon: Icons.schedule_rounded,
                  label: '${profile.weeklyHours} hrs/week',
                ),
              if (hasWorkMode)
                _PreferenceChip(
                  icon: Icons.laptop_mac_rounded,
                  label: profile.workMode.trim(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreferenceChip extends StatelessWidget {
  const _PreferenceChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: semantic.primaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5.sp, color: semantic.primary),
          SizedBox(width: 5.w),
          Text(
            label,
            style: WorkspaceTokens.bodyStyle(
              context: context,
              fontSize: 11.5.sp,
            ).copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
