import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import '../../domain/entities/explore_project_entity.dart';

class ProjectCard extends StatelessWidget {
  final ExploreProjectEntity project;
  final VoidCallback onTap;
  final bool compactGrid;

  const ProjectCard({
    super.key,
    required this.project,
    required this.onTap,
    this.compactGrid = false,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final openSeats = project.resolvedOpenSeats;
    final openRoles = project.openRoles.where((r) => !r.filled).toList();
    final isOpen = project.isOpenForApplications;

    return Container(
      decoration: BoxDecoration(
        color: semantic.card,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: semantic.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.065),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Landscape Image Area
              Stack(
                children: [
                  ProjectCoverImage(
                    imageUrl: project.imageUrl,
                    domain: project.category,
                    projectTitle: project.title,
                    aspectRatio: compactGrid ? 16 / 9.5 : 16 / 8.8,
                    semanticLabel: '${project.title} cover image',
                    overlayGradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.16),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.34),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                  PositionedDirectional(
                    top: 10.h,
                    start: 10.w,
                    child: ProjectDomainBadge(
                      domain: project.category,
                      frosted: true,
                      compact: true,
                    ),
                  ),
                  PositionedDirectional(
                    top: 10.h,
                    end: 10.w,
                    child: isOpen && openSeats > 0
                        ? ProjectStatusBadge.openSeats(openSeats)
                        : ProjectStatusBadge.status(
                            project.status,
                            isAccepting: isOpen,
                          ),
                  ),
                  PositionedDirectional(
                    bottom: 8.h,
                    end: 10.w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.5.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blackColor2.withValues(alpha: 0.52),
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusRound,
                        ),
                      ),
                      child: Text(
                        project.age,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.whiteColor,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // 2. Information Area
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            project.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.subtitle.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 16.sp,
                            ),
                          ),
                        ),
                        if (project.match.trim().isNotEmpty) ...[
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightGreenColor,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusRound,
                              ),
                            ),
                            child: Text(
                              project.match,
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.greenColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.sp,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 5.h),
                    Text(
                      project.description.isEmpty
                          ? 'Collaborate with a cross-functional team on ${project.title}.'
                          : project.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textSecondary,
                        fontSize: 12.sp,
                        height: 1.45,
                      ),
                    ),
                    if (project.stack.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      ProjectTechnologyChips(
                        technologies: project.stack,
                        maxVisible: compactGrid ? 3 : 4,
                      ),
                    ],
                    if (openRoles.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Row(
                        children: [
                          Icon(
                            Icons.person_search_outlined,
                            size: 14.sp,
                            color: AppColors.primaryColor,
                          ),
                          SizedBox(width: 5.w),
                          Expanded(
                            child: Text(
                              'Seeking: ${openRoles.take(2).map((r) => r.title).join(', ')}${openRoles.length > 2 ? ' +${openRoles.length - 2}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.sp,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: 10.h),
                    Divider(height: 1, color: AppColors.bordercl),
                    SizedBox(height: 10.h),

                    // 3. Metadata & Action Area
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ProjectMetadataRow(
                          membersCount: project.members,
                          totalMembers: project.totalMembers,
                          commitment: project.commitment,
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 7.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusRound,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'View Project',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles.caption2.copyWith(
                                    fontFamily: AppFonts.Poppins,
                                    color: AppColors.whiteColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 13.sp,
                                color: AppColors.whiteColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
