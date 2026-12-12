import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';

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
    final visual = ProjectImageResolver.domainVisual(project.domainId);
    final domainLabel = project.domainId.trim().isEmpty
        ? 'Featured'
        : visual.label;

    final highlightChips = _uniqueHighlights(project);

    return GestureDetector(
      onTap: onViewProject,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26.r),
          boxShadow: [
            BoxShadow(
              color: visual.accentColor.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ProjectCoverImage(
                imageUrl: project.imageUrl,
                domain: project.domainId,
                projectTitle: project.projectName,
                overlayGradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.14),
                    const Color(0xFF170D30).withValues(alpha: 0.54),
                    const Color(0xFF120A26).withValues(alpha: 0.90),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(18.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.r,
                            vertical: 5.r,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.blackColor2.withValues(
                              alpha: 0.42,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusRound,
                            ),
                            border: Border.all(
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.30,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                visual.icon,
                                size: 12,
                                color: AppColors.whiteColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                domainLabel,
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.whiteColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (project.totalOpenSeats > 0)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 11.r,
                              vertical: 5.r,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.orangeColor,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusRound,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.orangeColor.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              project.totalOpenSeats == 1
                                  ? '1 seat open'
                                  : '${project.totalOpenSeats} seats open',
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.whiteColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          project.projectName.trim().isEmpty
                              ? 'Untitled Project'
                              : project.projectName.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.headline2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.whiteColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 20,
                            height: 1.2,
                          ),
                        ),
                        if (project.problemStatement.trim().isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            project.problemStatement.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.88,
                              ),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: highlightChips
                                    .take(2)
                                    .map(
                                      (chip) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.whiteColor
                                              .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(
                                            AppSizes.radiusRound,
                                          ),
                                          border: Border.all(
                                            color: AppColors.whiteColor
                                                .withValues(alpha: 0.16),
                                          ),
                                        ),
                                        child: Text(
                                          chip,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyles.caption2.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            color: AppColors.whiteColor,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: onViewProject,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.whiteColor,
                                foregroundColor: AppColors.primaryColor,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                                    'View Project',
                                    style: TextStyles.caption2.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: AppColors.primaryColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: AppColors.primaryColor,
                                  ),
                                ],
                              ),
                            ),
                          ],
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

  static List<String> _uniqueHighlights(HomeProjectEntity project) {
    final seen = <String>{};
    final result = <String>[];

    void addCandidate(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      final key = clean.toLowerCase();
      if (seen.add(key)) {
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
