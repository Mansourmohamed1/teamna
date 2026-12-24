import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/featured_project_card.dart';
import 'package:t2mna/features/home/presentation/widgets/project_carousel_indicator.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';

class FeaturedProjectsSection extends StatefulWidget {
  const FeaturedProjectsSection({
    super.key,
    required this.projects,
    required this.onViewProject,
    this.onExploreAll,
    this.errorMessage,
    this.onRetry,
  });

  final List<HomeProjectEntity> projects;
  final ValueChanged<HomeProjectEntity> onViewProject;
  final VoidCallback? onExploreAll;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  State<FeaturedProjectsSection> createState() =>
      _FeaturedProjectsSectionState();
}

class _FeaturedProjectsSectionState extends State<FeaturedProjectsSection> {
  late final PageController _pageController;
  Timer? _autoPlayTimer;
  Timer? _resumeTimer;
  int _currentPage = 0;
  bool _userInteracting = false;
  bool _disableAnimations = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.88);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_initialized || _disableAnimations != disableAnimations) {
      _initialized = true;
      _disableAnimations = disableAnimations;
      _restartAutoPlay();
    }
  }

  @override
  void didUpdateWidget(covariant FeaturedProjectsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.projects.length != oldWidget.projects.length) {
      if (_currentPage >= widget.projects.length) {
        _currentPage = 0;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      }
      _restartAutoPlay();
    }
  }

  void _restartAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
    if (!mounted || widget.projects.length <= 1 || _disableAnimations) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _userInteracting || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % widget.projects.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _pauseAutoPlay() {
    _userInteracting = true;
    _resumeTimer?.cancel();
    _resumeTimer = null;
  }

  void _resumeAutoPlay() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _userInteracting = false;
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _resumeTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDesign.padding;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final cardHeight = 248.h.clamp(246.0, 320.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: HomeSectionHeader(
            eyebrow: ar ? 'احلم لتبني' : 'Dream to build',
            title: ar ? 'فرص مميزة' : 'Featured Opportunities',
            subtitle: ar
                ? 'مشاريع مفتوحة مختارة لك'
                : 'Handpicked open projects for you',
            actionLabel: widget.onExploreAll != null
                ? (ar ? 'استكشف الكل' : 'Explore all')
                : null,
            onActionTap: widget.onExploreAll,
          ),
        ),
        SizedBox(height: 14.h),
        if (widget.errorMessage != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: WorkspaceErrorState(
              title: ar
                  ? 'المشاريع المميزة غير متاحة'
                  : 'Featured Projects Unavailable',
              message: widget.errorMessage!,
              onRetry: widget.onRetry,
            ),
          )
        else if (widget.projects.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: WorkspaceEmptyState(
              icon: Icons.rocket_launch_outlined,
              iconColor: AppColors.primaryColor,
              title: ar
                  ? 'لا توجد توصيات جديدة حالياً'
                  : 'No new recommendations right now',
              subtitle: ar
                  ? 'لقد استكشفت أو انضممت إلى المشاريع المتاحة حالياً. تفقد استكشاف لمتابعة الفرق المنشورة حديثاً.'
                  : 'You have explored or joined the currently eligible projects. Check Explore for newly published teams.',
              actionLabel: widget.onExploreAll != null
                  ? (ar ? 'افتح استكشاف' : 'Open Explore')
                  : null,
              onAction: widget.onExploreAll,
            ),
          )
        else if (widget.projects.length == 1)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: SizedBox(
              height: cardHeight,
              child: HomeFeaturedCard(
                project: widget.projects.first,
                onViewProject: () =>
                    widget.onViewProject(widget.projects.first),
              ),
            ),
          )
        else ...[
          SizedBox(
            height: cardHeight,
            child: Listener(
              onPointerDown: (_) => _pauseAutoPlay(),
              onPointerUp: (_) => _resumeAutoPlay(),
              onPointerCancel: (_) => _resumeAutoPlay(),
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification &&
                      notification.dragDetails != null) {
                    _pauseAutoPlay();
                  } else if (notification is ScrollEndNotification) {
                    _resumeAutoPlay();
                  }
                  return false;
                },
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
                        scale: _disableAnimations || isActive ? 1.0 : 0.96,
                        duration: _disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: HomeFeaturedCard(
                          project: project,
                          onViewProject: () => widget.onViewProject(project),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          ProjectCarouselIndicator(
            itemCount: widget.projects.length,
            currentIndex: _currentPage,
            onDotTap: (index) {
              if (!_pageController.hasClients) return;
              _pauseAutoPlay();
              _pageController.animateToPage(
                index,
                duration: _disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
              );
              _resumeAutoPlay();
            },
          ),
        ],
      ],
    );
  }
}
