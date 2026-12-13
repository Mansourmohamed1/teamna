import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ProfileStatsSection extends StatelessWidget {
  const ProfileStatsSection({super.key, required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Row(
        children: [
          Expanded(
            child: _StatTile(
              label: 'Projects',
              value: '${profile.projectsCount}',
              icon: Icons.folder_outlined,
            ),
          ),
          _Divider(),
          Expanded(
            child: _StatTile(
              label: 'Tasks Done',
              value: '${profile.tasksCompletedCount}',
              icon: Icons.task_alt_rounded,
            ),
          ),
          _Divider(),
          Expanded(
            child: _StatTile(
              label: 'Skills',
              value: '${profile.skills.length}',
              icon: Icons.code_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18.sp, color: AppColors.primaryColor),
        SizedBox(height: 6.h),
        Text(
          value,
          style: WorkspaceTokens.headingStyle(
            context: context,
            fontSize: 16.sp,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          label,
          style: WorkspaceTokens.captionStyle(
            context: context,
            fontSize: 11.sp,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(width: 1, height: 36.h, color: semantic.divider);
  }
}
