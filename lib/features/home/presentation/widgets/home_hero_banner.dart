import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

/// Data model for a single layered editorial slide in [HomeHeroBanner].
class HomeHeroSlide {
  const HomeHeroSlide({
    required this.imageAsset,
    required this.title,
    this.subtitle,
    this.onTap,
    this.panelColor = const Color(0xFF2B1C47),
    this.artAlignment = AlignmentDirectional.bottomEnd,
    this.artTopOffset = 0.0,
  });

  final String imageAsset;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color panelColor;
  final AlignmentGeometry artAlignment;
  final double artTopOffset;

  /// Approved three-slide Teamna Hero Banner campaign with per-slide
  /// complementary panel colors and artwork positioning.
  static List<HomeHeroSlide> defaultCampaignSlides({VoidCallback? onSlideTap}) {
    return [
      HomeHeroSlide(
        imageAsset: AppAssets.heroTeamworkIdea,
        title: 'Dream Together',
        panelColor: const Color(0xFF4C2A91),
        artAlignment: AlignmentDirectional.bottomEnd,
        artTopOffset: -8.0,
        onTap: onSlideTap,
      ),
      HomeHeroSlide(
        imageAsset: AppAssets.heroTeamworkCollaboration,
        title: 'Build Together',
        panelColor: const Color(0xFF422782),
        artAlignment: AlignmentDirectional.bottomEnd,
        artTopOffset: -4.0,
        onTap: onSlideTap,
      ),
      HomeHeroSlide(
        imageAsset: AppAssets.heroTeamworkCelebration,
        title: 'Achieve Together',
        panelColor: const Color(0xFF512B96),
        artAlignment: AlignmentDirectional.bottomEnd,
        artTopOffset: -10.0,
        onTap: onSlideTap,
      ),
    ];
  }
}

/// Layered, reference-based Hero Banner carousel for the Home screen.
///
/// Layer 1 renders the rounded colored content panel in the lower/main area.
/// Layer 2 renders the original [Image.asset] in a separate unclipped layer
/// that overlaps the panel and extends into the reserved upper headroom.
class HomeHeroBanner extends StatefulWidget {
  const HomeHeroBanner({
    super.key,
    required this.slides,
    this.autoPlay = true,
    this.autoPlayInterval = const Duration(seconds: 6),
  });

  final List<HomeHeroSlide> slides;
  final bool autoPlay;
  final Duration autoPlayInterval;

  @override
  State<HomeHeroBanner> createState() => _HomeHeroBannerState();
}

class _HomeHeroBannerState extends State<HomeHeroBanner> {
  late final PageController _controller;

  Timer? _timer;
  Timer? _resumeTimer;

  int _page = 0;

  bool _disableAnimations = false;
  bool _dependenciesInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: .93);
  }

  // MediaQuery must be accessed here, NOT inside initState.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (!_dependenciesInitialized || _disableAnimations != disableAnimations) {
      _dependenciesInitialized = true;
      _disableAnimations = disableAnimations;

      _pauseForInteraction();
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(covariant HomeHeroBanner oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.autoPlay != widget.autoPlay ||
        oldWidget.autoPlayInterval != widget.autoPlayInterval ||
        oldWidget.slides.length != widget.slides.length) {
      _pauseForInteraction();

      if (_page >= widget.slides.length) {
        _page = 0;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _controller.hasClients) {
            _controller.jumpToPage(0);
          }
        });
      }

      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = null;

    if (!mounted ||
        !widget.autoPlay ||
        widget.slides.length < 2 ||
        _disableAnimations) {
      return;
    }

    _timer = Timer.periodic(widget.autoPlayInterval, (_) {
      if (!mounted || !_controller.hasClients) return;

      final next = (_page + 1) % widget.slides.length;

      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _pauseForInteraction() {
    _timer?.cancel();
    _timer = null;
    _resumeTimer?.cancel();
    _resumeTimer = null;
  }

  void _resumeAfterInteraction() {
    _pauseForInteraction();

    if (!widget.autoPlay || widget.slides.length < 2 || _disableAnimations) {
      return;
    }

    _resumeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _timer == null) {
        _startTimer();
      }
    });
  }

  void _goToPage(int page) {
    if (!_controller.hasClients || page < 0 || page >= widget.slides.length) {
      return;
    }

    _pauseForInteraction();

    if (_disableAnimations) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }

    _resumeAfterInteraction();
  }

  @override
  void dispose() {
    _pauseForInteraction();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slides.isEmpty) {
      return const SizedBox.shrink();
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isTablet = screenWidth >= 600;
    final panelHeight = isTablet ? 234.0 : 188.h.clamp(174.0, 214.0).toDouble();
    final topOverflow = isTablet ? 50.0 : 42.h;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: panelHeight + topOverflow,
          child: Listener(
            onPointerDown: (_) => _pauseForInteraction(),
            onPointerUp: (_) => _resumeAfterInteraction(),
            onPointerCancel: (_) => _resumeAfterInteraction(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _pauseForInteraction();
                }

                if (notification is ScrollEndNotification) {
                  _resumeAfterInteraction();
                }

                return false;
              },
              child: PageView.builder(
                controller: _controller,
                clipBehavior: Clip.none,
                itemCount: widget.slides.length,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (value) {
                  if (!mounted) return;
                  setState(() => _page = value);
                },
                itemBuilder: (context, index) {
                  final slide = widget.slides[index];
                  return Padding(
                    padding: EdgeInsetsDirectional.only(end: 10.w),
                    child: _AnimatedHeroSlide(
                      controller: _controller,
                      index: index,
                      disableAnimations: _disableAnimations,
                      child: _LayeredHeroCard(
                        slide: slide,
                        isTablet: isTablet,
                        topOverflow: topOverflow,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (widget.slides.length > 1)
          Padding(
            padding: EdgeInsets.only(top: 10.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.slides.length, (index) {
                final selected = index == _page;

                return Semantics(
                  button: true,
                  selected: selected,
                  label: 'Slide ${index + 1} of ${widget.slides.length}',
                  child: GestureDetector(
                    onTap: () => _goToPage(index),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 6.h,
                      ),
                      child: AnimatedContainer(
                        duration: _disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        width: selected ? 22.w : 7.w,
                        height: 7.w,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryColor
                              : AppColors.primaryColor.withValues(alpha: .22),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _AnimatedHeroSlide extends StatelessWidget {
  const _AnimatedHeroSlide({
    required this.controller,
    required this.index,
    required this.disableAnimations,
    required this.child,
  });

  final PageController controller;
  final int index;
  final bool disableAnimations;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (disableAnimations) return child;

    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        var delta = 0.0;
        if (controller.hasClients && controller.position.hasContentDimensions) {
          final currentPage =
              controller.page ?? controller.initialPage.toDouble();
          delta = (index - currentPage).clamp(-1.0, 1.0);
        }

        final opacity = (1.0 - delta.abs() * 0.30).clamp(0.70, 1.0);
        final scale = (1.0 - delta.abs() * 0.025).clamp(0.975, 1.0);

        return Opacity(
          opacity: opacity,
          child: Transform.scale(scale: scale, child: child),
        );
      },
    );
  }
}

class _LayeredHeroCard extends StatelessWidget {
  const _LayeredHeroCard({
    required this.slide,
    required this.isTablet,
    required this.topOverflow,
  });

  final HomeHeroSlide slide;
  final bool isTablet;
  final double topOverflow;

  @override
  Widget build(BuildContext context) {
    final hasTitle = slide.title.trim().isNotEmpty;
    final hasSubtitle =
        slide.subtitle != null && slide.subtitle!.trim().isNotEmpty;
    final hasText = hasTitle || hasSubtitle;
    final radius = BorderRadius.circular(26.r);

    return Semantics(
      button: slide.onTap != null,
      label: hasSubtitle ? '${slide.title}. ${slide.subtitle}' : slide.title,
      child: GestureDetector(
        onTap: slide.onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            // Layer 1: Rounded deep-purple content panel in the lower/main area.
            Positioned.fill(
              top: topOverflow,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(slide.panelColor, Colors.white, 0.12)!,
                      slide.panelColor,
                      Color.lerp(slide.panelColor, Colors.black, 0.18)!,
                    ],
                  ),
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: slide.panelColor.withValues(alpha: .32),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
              ),
            ),

            // Layer 2: Original artwork overlapping the panel and extending
            // into the upper area without being clipped by ClipRRect.
            Positioned.fill(
              top: slide.artTopOffset,
              child: Align(
                alignment: slide.artAlignment,
                child: FractionallySizedBox(
                  widthFactor: isTablet ? 0.66 : 0.76,
                  heightFactor: 1.0,
                  child: Image.asset(
                    slide.imageAsset,
                    fit: BoxFit.contain,
                    alignment: slide.artAlignment,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 40.sp,
                          color: Colors.white.withValues(alpha: .5),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Layer 3: Minimal headline positioned on the start side of the panel.
            if (hasText)
              PositionedDirectional(
                start: isTablet ? 26 : 20.w,
                bottom: isTablet ? 24 : 20.h,
                top: topOverflow + (isTablet ? 20 : 16.h),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isTablet ? 240 : 145.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasTitle)
                        Text(
                          slide.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.title2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: isTablet ? 24.0 : 19.sp,
                            letterSpacing: 0.2,
                            height: 1.15,
                          ),
                        ),
                      if (hasSubtitle) ...[
                        SizedBox(height: 4.h),
                        Text(
                          slide.subtitle!.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: Colors.white.withValues(alpha: .85),
                            fontSize: isTablet ? 13.5 : 11.5.sp,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
