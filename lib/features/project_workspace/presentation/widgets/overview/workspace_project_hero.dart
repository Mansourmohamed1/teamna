import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class WorkspaceProjectHero extends StatefulWidget {
  final ProjectWorkspaceModel project;
  final String currentUserRoleLabel;
  final bool isLeader;

  const WorkspaceProjectHero({
    super.key,
    required this.project,
    required this.currentUserRoleLabel,
    required this.isLeader,
  });

  @override
  State<WorkspaceProjectHero> createState() => _WorkspaceProjectHeroState();
}

class _WorkspaceProjectHeroState extends State<WorkspaceProjectHero> {
  bool _expandedDescription = false;

  String _projectMonogram(String name) {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return 'P';
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  String _formatDomain(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed
        .split(RegExp(r'[\s_-]+'))
        .where((e) => e.isNotEmpty)
        .map((e) => '${e[0].toUpperCase()}${e.substring(1).toLowerCase()}')
        .join(' ');
  }

  _ProjectStatusStyle _statusStyle(String rawStatus) {
    final normalized = rawStatus.trim().toLowerCase();
    switch (normalized) {
      case 'published':
      case 'active':
        return _ProjectStatusStyle(
          label: normalized == 'active' ? 'Active' : 'Published',
          dotColor: AppColors.greenColor,
          backgroundColor: AppColors.whiteColor.withValues(alpha: 0.16),
          textColor: AppColors.whiteColor,
        );
      case 'completed':
        return _ProjectStatusStyle(
          label: 'Completed',
          dotColor: const Color(0xFF93C5FD),
          backgroundColor: AppColors.whiteColor.withValues(alpha: 0.16),
          textColor: AppColors.whiteColor,
        );
      case 'draft':
        return _ProjectStatusStyle(
          label: 'Draft',
          dotColor: AppColors.orangeColor,
          backgroundColor: AppColors.whiteColor.withValues(alpha: 0.16),
          textColor: AppColors.whiteColor,
        );
      case 'archived':
        return _ProjectStatusStyle(
          label: 'Archived',
          dotColor: AppColors.blurcl,
          backgroundColor: AppColors.whiteColor.withValues(alpha: 0.16),
          textColor: AppColors.whiteColor,
        );
      default:
        return _ProjectStatusStyle(
          label: rawStatus.trim().isEmpty ? 'Workspace' : rawStatus.trim(),
          dotColor: AppColors.orangeColor,
          backgroundColor: AppColors.whiteColor.withValues(alpha: 0.16),
          textColor: AppColors.whiteColor,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final projectName = project.projectName.trim().isNotEmpty
        ? project.projectName.trim()
        : 'Untitled Project';
    final description = project.problemStatement.trim();
    final domain = _formatDomain(project.domainId);
    final statusStyle = _statusStyle(project.status);
    final hasCommitment =
        project.commitment.durationWeeks > 0 ||
        project.commitment.weeklyHours > 0;
    final techItems = project.techStack
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusXxl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusXxl),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -34.w,
              top: -42.h,
              child: Container(
                width: 140.w,
                height: 140.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.purple500.withValues(alpha: 0.34),
                ),
              ),
            ),
            PositionedDirectional(
              end: 36.w,
              bottom: -56.h,
              child: Container(
                width: 105.w,
                height: 105.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.whiteColor.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(18.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44.w,
                        height: 44.w,
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: AppColors.whiteColor.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _projectMonogram(projectName),
                            style: TextStyles.body.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 15.sp,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Wrap(
                          spacing: 8.w,
                          runSpacing: 6.h,
                          alignment: WrapAlignment.end,
                          children: [
                            _HeroBadge(
                              dotColor: statusStyle.dotColor,
                              label: statusStyle.label,
                              backgroundColor: statusStyle.backgroundColor,
                              textColor: statusStyle.textColor,
                            ),
                            _HeroRoleBadge(
                              label: widget.currentUserRoleLabel,
                              isLeader: widget.isLeader,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    projectName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.title1.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.whiteColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 20.sp,
                      height: 1.25,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Text(
                      description,
                      maxLines: _expandedDescription ? 12 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.whiteColor.withValues(alpha: 0.86),
                        fontSize: 12.5.sp,
                        height: 1.45,
                      ),
                    ),
                    if (description.length > 95)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _expandedDescription = !_expandedDescription;
                          });
                        },
                        child: Padding(
                          padding: EdgeInsets.only(top: 4.h),
                          child: Text(
                            _expandedDescription ? 'Show less' : 'Read more',
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.orangeColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ),
                      ),
                  ],
                  if (domain.isNotEmpty ||
                      hasCommitment ||
                      techItems.isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: [
                        if (domain.isNotEmpty)
                          _HeroMetaPill(
                            icon: Icons.category_outlined,
                            label: domain,
                            highlighted: true,
                          ),
                        if (hasCommitment)
                          _HeroMetaPill(
                            icon: Icons.schedule_rounded,
                            label: [
                              if (project.commitment.durationWeeks > 0)
                                '${project.commitment.durationWeeks}w',
                              if (project.commitment.weeklyHours > 0)
                                '${project.commitment.weeklyHours}h/w',
                            ].join(' · '),
                          ),
                        ...techItems
                            .take(3)
                            .map((tech) => _HeroMetaPill(label: tech)),
                        if (techItems.length > 3)
                          _HeroMetaPill(label: '+${techItems.length - 3}'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectStatusStyle {
  final String label;
  final Color dotColor;
  final Color backgroundColor;
  final Color textColor;

  const _ProjectStatusStyle({
    required this.label,
    required this.dotColor,
    required this.backgroundColor,
    required this.textColor,
  });
}

class _HeroBadge extends StatelessWidget {
  final Color dotColor;
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _HeroBadge({
    required this.dotColor,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7.w,
            height: 7.w,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          SizedBox(width: 6.w),
          Text(
            label,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroRoleBadge extends StatelessWidget {
  final String label;
  final bool isLeader;

  const _HeroRoleBadge({required this.label, required this.isLeader});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: isLeader
            ? AppColors.orangeColor
            : AppColors.whiteColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLeader ? Icons.workspace_premium_rounded : Icons.code_rounded,
            size: 13.sp,
            color: AppColors.whiteColor,
          ),
          SizedBox(width: 5.w),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 130.w),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.whiteColor,
                fontWeight: FontWeight.w700,
                fontSize: 11.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool highlighted;

  const _HeroMetaPill({
    this.icon,
    required this.label,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.whiteColor.withValues(alpha: 0.22)
            : AppColors.whiteColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSizes.radiusRound),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.sp, color: AppColors.whiteColor),
            SizedBox(width: 4.w),
          ],
          Text(
            label,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: AppColors.whiteColor,
              fontWeight: FontWeight.w500,
              fontSize: 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}
