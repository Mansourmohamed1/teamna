import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_state.dart';
import 'package:t2mna/features/Explore/presentation/widgets/explore_featured_carousel.dart';
import 'package:t2mna/features/Explore/presentation/widgets/explore_header_and_filters.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_filters_sheet.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/widgets/home_updates_sheet.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import 'project_details_screen.dart';

class ProjectScreen extends StatefulWidget {
  const ProjectScreen({super.key, this.cubit});

  final ExploreCubit? cubit;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  late final ExploreCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    _ownsCubit = widget.cubit == null;
    _cubit = widget.cubit ?? (getIt<ExploreCubit>()..startWatchingProjects());
  }

  @override
  void dispose() {
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(value: _cubit, child: const _ProjectScreenBody());
  }
}

class _ProjectScreenBody extends StatefulWidget {
  const _ProjectScreenBody();

  @override
  State<_ProjectScreenBody> createState() => _ProjectScreenBodyState();
}

class _ProjectScreenBodyState extends State<_ProjectScreenBody> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(ExploreCubit cubit, String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        cubit.updateSearch(value);
      }
    });
  }

  void _clearSearch(ExploreCubit cubit) {
    _searchDebounce?.cancel();
    _searchController.clear();
    cubit.updateSearch('');
  }

  HomeSummaryEntity? _maybeHomeSummary(BuildContext context) {
    try {
      return context.select<HomeCubit, HomeSummaryEntity?>((cubit) {
        final homeState = cubit.state;
        if (homeState is HomeLoaded) return homeState.summary;
        if (homeState is HomeError) return homeState.previousSummary;
        return null;
      });
    } catch (_) {}
    return null;
  }

  void _openNotificationsSheet(
    BuildContext context,
    HomeSummaryEntity summary,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => HomeUpdatesSheet(
        summary: summary,
        onActionTap: (action) {
          if (action.projectWorkspace != null ||
              action.applicationItem != null) {
            final projectId =
                action.projectWorkspace?.id ??
                action.applicationItem?.projectId ??
                '';
            if (projectId.isNotEmpty) {
              _openProjectDetails(
                context,
                context.read<ExploreCubit>(),
                projectId,
              );
            }
          }
        },
      ),
    );
  }

  void _openProjectDetails(
    BuildContext context,
    ExploreCubit cubit,
    String projectId,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ProjectDetailsScreen(projectId: projectId),
        ),
      ),
    );
  }

  Future<void> _showFilters(
    BuildContext context,
    ExploreCubit cubit,
    ExploreLoaded? loaded,
  ) async {
    final result = await showModalBottomSheet<ExploreFilterState>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      builder: (_) => ProjectFiltersSheet(
        initialFilters: loaded?.filters ?? const ExploreFilterState(),
        totalMatchingCount: loaded?.visibleProjects.length ?? 0,
        availableDomains: loaded?.availableDomains ?? const ['All'],
      ),
    );
    if (result != null) {
      cubit.applyFilters(result);
    }
  }

  Future<void> _onRefresh(ExploreCubit cubit) async {
    cubit.startWatchingProjects();
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  static String _sortLabel(ExploreSortOption option) {
    switch (option) {
      case ExploreSortOption.mostRelevant:
        return 'Most Relevant';
      case ExploreSortOption.latest:
        return 'Latest';
      case ExploreSortOption.mostOpenSeats:
        return 'Most Open Seats';
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeSummary = _maybeHomeSummary(context);
    final horizontalPad = AppDesign.padding;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return BlocBuilder<ExploreCubit, ExploreState>(
      builder: (context, state) {
        final cubit = context.read<ExploreCubit>();
        final isLoading = state is ExploreInitial || state is ExploreLoading;
        final loaded = state is ExploreLoaded ? state : null;
        final visibleProjects =
            loaded?.visibleProjects ?? const <ExploreProjectEntity>[];
        final featuredProjects =
            loaded?.featuredProjects ?? const <ExploreProjectEntity>[];
        final domains =
            loaded?.availableDomains ??
            const [
              'All',
              'EdTech',
              'Health',
              'Transport',
              'E-commerce',
              'Social',
              'FinTech',
            ];
        final selectedDomain = loaded?.selectedDomain ?? 'All';
        final activeFilterCount = loaded?.filters.activeFilterCount ?? 0;
        final currentQuery = loaded?.searchQuery ?? _searchController.text;
        final sortOption = loaded?.sortOption ?? ExploreSortOption.mostRelevant;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: TeamnaHomeBackground(
            child: SafeArea(
              bottom: false,
              child: RefreshIndicator(
                color: AppColors.primaryColor,
                backgroundColor: Theme.of(context).colorScheme.surface,
                onRefresh: () => _onRefresh(cubit),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPad,
                        12.h,
                        horizontalPad,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Section 1: Explore Header
                            ExploreHeader(
                              activeFilterCount: activeFilterCount,
                              onFilterTap: () =>
                                  _showFilters(context, cubit, loaded),
                              notificationCount:
                                  homeSummary?.whatsNextItems.length ?? 0,
                              onNotificationsTap: homeSummary != null
                                  ? () => _openNotificationsSheet(
                                      context,
                                      homeSummary,
                                    )
                                  : null,
                            ),
                            SizedBox(height: 16.h),

                            // Section 2: Smart Search
                            ExploreSearchBar(
                              controller: _searchController,
                              query: currentQuery,
                              activeFilterCount: activeFilterCount,
                              onChanged: (value) =>
                                  _onSearchChanged(cubit, value),
                              onClear: () => _clearSearch(cubit),
                              onFilterTap: () =>
                                  _showFilters(context, cubit, loaded),
                            ),
                            SizedBox(height: 12.h),

                            // Section 3: Domain Filters (no promo banner)
                            ExploreDomainFilters(
                              domains: domains,
                              selectedDomain: selectedDomain,
                              onDomainSelected: cubit.selectDomain,
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (isLoading)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          20.h,
                          horizontalPad,
                          118.h,
                        ),
                        sliver: const SliverToBoxAdapter(
                          child: ProjectLoadingSkeleton(itemCount: 3),
                        ),
                      )
                    else if (state is ExploreError)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          24.h,
                          horizontalPad,
                          118.h,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: ProjectErrorState(
                            title: 'Could Not Load Projects',
                            message: state.message,
                            onRetry: cubit.startWatchingProjects,
                          ),
                        ),
                      )
                    else ...[
                      // Section 4: Featured Projects Carousel
                      if (featuredProjects.isNotEmpty)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            22.h,
                            horizontalPad,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: ExploreFeaturedCarousel(
                              projects: featuredProjects,
                              onViewProject: (project) => _openProjectDetails(
                                context,
                                cubit,
                                project.id,
                              ),
                            ),
                          ),
                        ),

                      // Section 5: All Projects Header & Sort
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          24.h,
                          horizontalPad,
                          12.h,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Expanded(
                                child: HomeSectionHeader(
                                  eyebrow: 'Open Collaborations',
                                  title: 'All Projects',
                                  count: visibleProjects.length,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              _SortDropdownButton(
                                current: sortOption,
                                labelFor: _sortLabel,
                                onSelected: cubit.selectSortOption,
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (visibleProjects.isEmpty)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            6.h,
                            horizontalPad,
                            118.h,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: ProjectEmptyState(
                              title:
                                  currentQuery.trim().isNotEmpty ||
                                      activeFilterCount > 0 ||
                                      selectedDomain != 'All'
                                  ? 'No matching projects found'
                                  : 'No published projects yet',
                              subtitle:
                                  currentQuery.trim().isNotEmpty ||
                                      activeFilterCount > 0 ||
                                      selectedDomain != 'All'
                                  ? 'Try adjusting your search keywords, domain chip, or filter options.'
                                  : 'Be the first to launch a collaboration project and recruit teammates.',
                              actionLabel:
                                  currentQuery.trim().isNotEmpty ||
                                      activeFilterCount > 0 ||
                                      selectedDomain != 'All'
                                  ? 'Reset filters'
                                  : null,
                              onAction: () {
                                _searchDebounce?.cancel();
                                _searchController.clear();
                                cubit.resetAllFilters();
                              },
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            0,
                            horizontalPad,
                            118.h,
                          ),
                          sliver:
                              (MediaQuery.sizeOf(context).width -
                                      (horizontalPad * 2)) <
                                  560
                              ? SliverList.separated(
                                  itemCount: visibleProjects.length,
                                  separatorBuilder: (_, _) =>
                                      SizedBox(height: 14.h),
                                  itemBuilder: (context, i) {
                                    final project = visibleProjects[i];
                                    final card = ProjectCard(
                                      key: ValueKey(project.id),
                                      project: project,
                                      onTap: () => _openProjectDetails(
                                        context,
                                        cubit,
                                        project.id,
                                      ),
                                    );
                                    if (disableAnimations || i > 5) {
                                      return card;
                                    }
                                    return card
                                        .animate()
                                        .fadeIn(
                                          delay: (40 * i).ms,
                                          duration: 220.ms,
                                        )
                                        .slideY(
                                          begin: 0.04,
                                          end: 0,
                                          duration: 220.ms,
                                        );
                                  },
                                )
                              : SliverToBoxAdapter(
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final width = constraints.maxWidth;
                                      final columns = width >= 920 ? 3 : 2;

                                      final rows = <Widget>[];
                                      for (
                                        var i = 0;
                                        i < visibleProjects.length;
                                        i += columns
                                      ) {
                                        final rowItems = visibleProjects
                                            .skip(i)
                                            .take(columns)
                                            .toList();
                                        rows.add(
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (
                                                var c = 0;
                                                c < columns;
                                                c++
                                              ) ...[
                                                Expanded(
                                                  child: c < rowItems.length
                                                      ? ProjectCard(
                                                          project: rowItems[c],
                                                          compactGrid: true,
                                                          onTap: () =>
                                                              _openProjectDetails(
                                                                context,
                                                                cubit,
                                                                rowItems[c].id,
                                                              ),
                                                        )
                                                      : const SizedBox.shrink(),
                                                ),
                                                if (c < columns - 1)
                                                  SizedBox(width: 12.w),
                                              ],
                                            ],
                                          ),
                                        );
                                        if (i + columns <
                                            visibleProjects.length) {
                                          rows.add(SizedBox(height: 14.h));
                                        }
                                      }
                                      return Column(children: rows);
                                    },
                                  ),
                                ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SortDropdownButton extends StatelessWidget {
  const _SortDropdownButton({
    required this.current,
    required this.labelFor,
    required this.onSelected,
  });

  final ExploreSortOption current;
  final String Function(ExploreSortOption) labelFor;
  final ValueChanged<ExploreSortOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return PopupMenuButton<ExploreSortOption>(
      initialValue: current,
      onSelected: onSelected,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
      color: semantic.elevatedSurface,
      itemBuilder: (context) => ExploreSortOption.values
          .map(
            (option) => PopupMenuItem<ExploreSortOption>(
              value: option,
              child: Row(
                children: [
                  Icon(
                    option == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 16.sp,
                    color: option == current
                        ? AppColors.primaryColor
                        : AppColors.blurcl,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    labelFor(option),
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.textColor,
                      fontWeight: option == current
                          ? FontWeight.w600
                          : FontWeight.w500,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusRound),
          border: Border.all(
            color: AppColors.primaryColor.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.swap_vert_rounded,
              size: 15.sp,
              color: AppColors.primaryColor,
            ),
            SizedBox(width: 4.w),
            Text(
              labelFor(current),
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
