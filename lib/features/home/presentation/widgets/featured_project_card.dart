import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';

/// Full-bleed glossy project carousel card matching the visual language of
/// Explore's Featured Projects carousel while preserving Home project data and
/// navigation callbacks.
class HomeFeaturedCard extends StatelessWidget {
  const HomeFeaturedCard({
    super.key,
    required this.project,
    required this.onViewProject,
  });

  final HomeProjectEntity project;
  final VoidCallback onViewProject;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final visual = ProjectImageResolver.domainVisual(project.domainId);
    final chips = _uniqueHighlights(project);
    final title = project.projectName.trim().isEmpty
        ? (ar ? 'مشروع بدون اسم' : 'Untitled project')
        : project.projectName.trim();
    final description = project.problemStatement.trim();
    final metaParts = <String>[
      if (project.activeMembers > 0)
        ar
            ? '${project.activeMembers} أعضاء'
            : '${project.activeMembers} ${project.activeMembers == 1 ? 'member' : 'members'}',
      if (project.hoursPerWeek.trim().isNotEmpty) project.hoursPerWeek.trim(),
      if (project.duration.trim().isNotEmpty) project.duration.trim(),
    ];
    final metaLine = metaParts.join(' · ');
    final radius = BorderRadius.circular(24.r);

    return GestureDetector(
      onTap: onViewProject,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: visual.accentColor.withValues(alpha: 0.24),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Full-bleed project cover image with readability scrim.
              ProjectCoverImage(
                imageUrl: project.imageUrl,
                domain: project.domainId,
                projectTitle: title,
                enablePreview: false,
                semanticLabel: '$title project cover',
                overlayGradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.16),
                    const Color(0xFF170D30).withValues(alpha: 0.56),
                    const Color(0xFF120A26).withValues(alpha: 0.92),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
              // Subtle glossy glass edge highlight matching Explore's finish.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: AppColors.whiteColor.withValues(alpha: 0.20),
                        width: 1,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.whiteColor.withValues(alpha: 0.14),
                          Colors.transparent,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.34, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              // Layered information & action overlay.
              Padding(
                padding: EdgeInsets.all(16.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ProjectDomainBadge(
                          domain: project.domainId,
                          frosted: true,
                          compact: true,
                        ),
                        if (project.totalOpenSeats > 0)
                          ar
                              ? ProjectStatusBadge(
                                  label: project.totalOpenSeats == 1
                                      ? 'مقعد واحد متاح'
                                      : '${project.totalOpenSeats} مقاعد متاحة',
                                  foregroundColor: AppColors.whiteColor,
                                  backgroundColor: AppColors.orangeColor,
                                  icon: Icons.person_add_alt_1_rounded,
                                )
                              : ProjectStatusBadge.openSeats(
                                  project.totalOpenSeats,
                                )
                        else
                          ProjectStatusBadge.status(
                            project.status,
                            isAccepting: project.totalOpenSeats > 0,
                          ),
                      ],
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.headline2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 19.sp.clamp(17.0, 22.0),
                              height: 1.2,
                            ),
                          ),
                          if (description.isNotEmpty) ...[
                            SizedBox(height: 4.h.clamp(3.0, 6.0)),
                            Text(
                              description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.whiteColor.withValues(
                                  alpha: 0.88,
                                ),
                                fontSize: 11.5.sp.clamp(10.5, 13.0),
                                height: 1.35,
                              ),
                            ),
                          ],
                          SizedBox(height: 10.h.clamp(6.0, 12.0)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (chips.isNotEmpty)
                                      ProjectTechnologyChips(
                                        technologies: chips,
                                        maxVisible: 2,
                                        darkSurface: true,
                                      ),
                                    if (metaLine.isNotEmpty) ...[
                                      SizedBox(height: 6.h.clamp(4.0, 8.0)),
                                      Text(
                                        metaLine,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyles.caption2.copyWith(
                                          fontFamily: AppFonts.Poppins,
                                          color: AppColors.whiteColor
                                              .withValues(alpha: 0.80),
                                          fontSize: 10.5.sp.clamp(10.0, 12.0),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              ElevatedButton(
                                onPressed: onViewProject,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.whiteColor,
                                  foregroundColor: AppColors.primaryColor,
                                  elevation: 0,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 13.w.clamp(11.0, 16.0),
                                    vertical: 9.h.clamp(8.0, 11.0),
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSizes.radiusRound,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      ar ? 'عرض المشروع' : 'View Project',
                                      style: TextStyles.caption2.copyWith(
                                        fontFamily: AppFonts.Poppins,
                                        color: AppColors.primaryColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.sp.clamp(10.5, 12.5),
                                      ),
                                    ),
                                    SizedBox(width: 4.w),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 14.sp.clamp(13.0, 16.0),
                                      color: AppColors.primaryColor,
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
            ],
          ),
        ),
      ),
    );
  }

  static List<String> _uniqueHighlights(HomeProjectEntity project) {
    final seen = <String>{};
    final result = <String>[];

    void addCandidate(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      if (seen.add(clean.toLowerCase())) {
        result.add(clean);
      }
    }

    for (final role in project.roles) {
      addCandidate(role.title);
    }
    for (final tech in project.techStack) {
      addCandidate(tech);
    }
    return result;
  }
}
