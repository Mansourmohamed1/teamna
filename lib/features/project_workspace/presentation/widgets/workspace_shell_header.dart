import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class WorkspaceShellHeader extends StatelessWidget {
  const WorkspaceShellHeader({
    super.key,
    required this.project,
    required this.roleLabel,
    required this.isLeaderRole,
    required this.onSettingsTap,
    this.onBackTap,
  });

  final ProjectWorkspaceModel project;
  final String roleLabel;
  final bool isLeaderRole;
  final VoidCallback onSettingsTap;
  final VoidCallback? onBackTap;

  @override
  Widget build(BuildContext context) {
    final projectName = project.projectName.trim().isEmpty
        ? 'Project Workspace'
        : project.projectName.trim();
    final domain = WorkspaceTokens.formatLabel(project.domainId);

    return Container(
      color: AppColors.whiteColor,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(14.w, 8.h, 14.w, 10.h),
          child: Row(
            children: [
              _HeaderIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: onBackTap ?? () => Navigator.maybePop(context),
              ),
              SizedBox(width: 10.w),
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                alignment: Alignment.center,
                child: Text(
                  WorkspaceTokens.initialsFor(projectName, fallback: 'P'),
                  style: TextStyles.caption.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: AppColors.whiteColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.sp,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      projectName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.cardTitleStyle(fontSize: 15.5.sp),
                    ),
                    SizedBox(height: 2.h),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 1.5.h,
                          ),
                          decoration: BoxDecoration(
                            color: isLeaderRole
                                ? WorkspaceTokens.softOrange
                                : AppColors.lightPurpleColor,
                            borderRadius: BorderRadius.circular(
                              WorkspaceTokens.pillRadius,
                            ),
                          ),
                          child: Text(
                            roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: isLeaderRole
                                  ? AppColors.orangeColor
                                  : AppColors.primaryColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.sp,
                            ),
                          ),
                        ),
                        if (domain.isNotEmpty) ...[
                          SizedBox(width: 6.w),
                          Flexible(
                            child: Text(
                              '· $domain',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: WorkspaceTokens.captionStyle(
                                fontSize: 11.sp,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              _HeaderIconButton(
                icon: Icons.settings_outlined,
                tooltip: 'Project settings',
                onTap: onSettingsTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.backgroundColor.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12.r),
          child: SizedBox(
            width: 38.w,
            height: 38.w,
            child: Icon(icon, size: 19.sp, color: AppColors.textColor),
          ),
        ),
      ),
    );
  }
}
