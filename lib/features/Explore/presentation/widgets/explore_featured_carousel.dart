import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/project_carousel_indicator.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class ExploreFeaturedCarousel extends StatefulWidget {
  const ExploreFeaturedCarousel({
    super.key,
    required this.projects,
    required this.onViewProject,
  });

  final List<ExploreProjectEntity> projects;
  final ValueChanged<ExploreProjectEntity> onViewProject;

  @override
  State<ExploreFeaturedCarousel> createState() =>
      _ExploreFeaturedCarouselState();
}

class _ExploreFeaturedCarouselState extends State<ExploreFeaturedCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.88);
  }

  @override
  void didUpdateWidget(covariant ExploreFeaturedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentPage >= widget.projects.length && widget.projects.isNotEmpty) {
      _currentPage = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.projects.isEmpty) {
      return const SizedBox.shrink();
    }

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          eyebrow: 'Recommended',
          title: 'Featured Projects',
          subtitle: 'Active teams with open seats matching your discovery',
          count: widget.projects.length,
        ),
        SizedBox(height: 12.h),
        if (widget.projects.length == 1)
          SizedBox(
            height: 248.h.clamp(246.0, 320.0),
            child: _FeaturedExploreCard(
              project: widget.projects.first,
              onTap: () => widget.onViewProject(widget.projects.first),
            ),
          )
        else ...[
          SizedBox(
            height: 248.h.clamp(246.0, 320.0),
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.projects.length,
              onPageChanged: (index) {
                if (mounted) setState(() => _currentPage = index);
              },
              itemBuilder: (context, index) {
                final project = widget.projects[index];
                final isActive = index == _currentPage;
                return Padding(
                  padding: EdgeInsetsDirectional.only(end: 10.w),
                  child: AnimatedScale(
                    scale: disableAnimations || isActive ? 1.0 : 0.96,
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _FeaturedExploreCard(
                      project: project,
                      onTap: () => widget.onViewProject(project),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 12.h),
          ProjectCarouselIndicator(
            itemCount: widget.projects.length,
            currentIndex: _currentPage,
            onDotTap: (index) {
              if (!_pageController.hasClients) return;
              _pageController.animateToPage(
                index,
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
              );
            },
          ),
        ],
      ],
    );
  }
}

class _FeaturedExploreCard extends StatelessWidget {
  const _FeaturedExploreCard({required this.project, required this.onTap});

  final ExploreProjectEntity project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = ProjectImageResolver.domainVisual(project.category);
    final openSeats = project.resolvedOpenSeats;
    final openRoles = project.openRoles
        .where((r) => !r.filled)
        .map((r) => r.title)
        .toList();
    final chips = openRoles.isNotEmpty ? openRoles : project.stack;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24.r),
          boxShadow: [
            BoxShadow(
              color: visual.accentColor.withValues(alpha: 0.22),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ProjectCoverImage(
                imageUrl: project.imageUrl,
                domain: project.category,
                projectTitle: project.title,
                semanticLabel: '${project.title} project cover',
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
              Padding(
                padding: EdgeInsets.all(16.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        ProjectDomainBadge(
                          domain: project.category,
                          frosted: true,
                          compact: true,
                        ),
                        if (openSeats > 0)
                          ProjectStatusBadge.openSeats(openSeats)
                        else
                          ProjectStatusBadge.status(
                            project.status,
                            isAccepting: project.isOpenForApplications,
                          ),
                      ],
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            project.title,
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
                          if (project.description.trim().isNotEmpty) ...[
                            SizedBox(height: 4.h.clamp(3.0, 6.0)),
                            Text(
                              project.description.trim(),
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
                                    SizedBox(height: 6.h.clamp(4.0, 8.0)),
                                    Text(
                                      '${project.members}/${project.totalMembers} members · ${project.commitment}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyles.caption2.copyWith(
                                        fontFamily: AppFonts.Poppins,
                                        color: AppColors.whiteColor.withValues(
                                          alpha: 0.80,
                                        ),
                                        fontSize: 10.5.sp.clamp(10.0, 12.0),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              ElevatedButton(
                                onPressed: onTap,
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
                                      'View Project',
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
}
