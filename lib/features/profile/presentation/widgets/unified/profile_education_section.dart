import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ProfileEducationSection extends StatelessWidget {
  const ProfileEducationSection({super.key, required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final rows = <_InfoRowData>[
      if (profile.initiative.trim().isNotEmpty)
        _InfoRowData(
          Icons.school_outlined,
          'Initiative',
          profile.initiative.trim(),
        ),
      if (profile.trackTag.trim().isNotEmpty)
        _InfoRowData(Icons.route_outlined, 'Track', profile.trackTag.trim()),
      if (profile.batchTag.trim().isNotEmpty)
        _InfoRowData(
          Icons.tag_rounded,
          'Round / Batch',
          profile.batchTag.trim(),
        ),
      if (profile.level.trim().isNotEmpty)
        _InfoRowData(
          Icons.trending_up_rounded,
          'Experience Level',
          profile.level.trim(),
        ),
      if (profile.status.trim().isNotEmpty)
        _InfoRowData(
          Icons.info_outline_rounded,
          'Training Status',
          profile.status.trim(),
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkspaceSectionHeader(title: 'Education & Training'),
          SizedBox(height: 10.h),
          ...rows.map(
            (row) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Row(
                children: [
                  Icon(row.icon, size: 16.sp, color: AppColors.primaryColor),
                  SizedBox(width: 8.w),
                  Text(
                    '${row.label}: ',
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      fontSize: 12.5.sp,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.value,
                      style: WorkspaceTokens.bodyStyle(
                        context: context,
                        fontSize: 12.5.sp,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRowData {
  const _InfoRowData(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}
