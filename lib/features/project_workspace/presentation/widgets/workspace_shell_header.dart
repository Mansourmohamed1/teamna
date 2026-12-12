import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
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
    final status = project.status.trim().isNotEmpty
        ? WorkspaceTokens.formatLabel(project.status)
        : '';

    final compact = MediaQuery.sizeOf(context).width < 360;
    const curveHeight = 22.0;

    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: ProjectCoverImage(
              imageUrl: project.coverImageUrl,
              domain: project.domainId,
              projectTitle: projectName,
              fit: BoxFit.cover,
              overlayGradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.4, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.black.withValues(alpha: 0.15),
                  Colors.black.withValues(alpha: 0.78),
                ],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                14.w,
                8.h,
                14.w,
                curveHeight + 12.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _HeaderIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: onBackTap ?? () => Navigator.maybePop(context),
                      ),
                      _HeaderIconButton(
                        icon: Icons.settings_outlined,
                        tooltip: 'Project Settings',
                        onTap: onSettingsTap,
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 28.h : 40.h),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 4.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: isLeaderRole
                                  ? AppColors.orangeColor
                                  : AppColors.primaryColor,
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
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5.sp,
                              ),
                            ),
                          ),
                          if (domain.isNotEmpty)
                            _TranslucentBadge(label: domain),
                          if (status.isNotEmpty)
                            _TranslucentBadge(label: status),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        projectName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WorkspaceTokens.cardTitleStyle(
                          fontSize: compact ? 18.sp : 20.sp,
                          color: Colors.white,
                        ).copyWith(height: 1.2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: curveHeight,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundColor,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TranslucentBadge extends StatelessWidget {
  const _TranslucentBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 10.5.sp,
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
        color: Colors.black.withValues(alpha: 0.36),
        shape: const CircleBorder(
          side: BorderSide(color: Colors.white24),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38.w,
            height: 38.w,
            child: Icon(
              icon,
              size: 19.sp,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
