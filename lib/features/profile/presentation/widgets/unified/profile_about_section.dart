import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ProfileAboutSection extends StatelessWidget {
  const ProfileAboutSection({
    super.key,
    required this.bio,
    this.title = 'About',
  });

  final String bio;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (bio.trim().isEmpty) return const SizedBox.shrink();
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceSectionHeader(title: title),
          SizedBox(height: 8.h),
          Text(
            bio.trim(),
            style: WorkspaceTokens.bodyStyle(context: context, fontSize: 13.sp),
          ),
        ],
      ),
    );
  }
}
