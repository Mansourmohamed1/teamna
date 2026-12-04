import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/offline/presentation/widgets/connection_banner.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/shared/widgets/custom_search_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_state.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_filters_sheet.dart';
import 'package:t2mna/features/offline/presentation/cubit/connectivity_cubit.dart';

import 'project_details_screen.dart';

class ProjectScreen extends StatelessWidget {
  const ProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ExploreCubit>()..startWatchingProjects(),
      child: const _ProjectScreenBody(),
    );
  }
}

class _ProjectScreenBody extends StatefulWidget {
  const _ProjectScreenBody();

  @override
  State<_ProjectScreenBody> createState() => _ProjectScreenBodyState();
}

class _ProjectScreenBodyState extends State<_ProjectScreenBody> {
  final filters = const ['All', 'Needs Flutter', 'DEPI', 'Remote'];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ExploreCubit, ExploreState>(
      builder: (context, state) {
        final cubit = context.read<ExploreCubit>();
        final isLoading = state is ExploreInitial || state is ExploreLoading;
        final loaded = state is ExploreLoaded ? state : null;
        final visibleProjects =
            loaded?.visibleProjects ?? const <ExploreProjectEntity>[];
        final selectedTabIndex = loaded?.selectedTabIndex ?? 0;

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(AppDesign.padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Explore projects',
                    style: TextStyles.headline2.copyWith(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                   const ConnectionBanner(),  
                                    BlocBuilder<ConnectivityCubit, ConnectionStatus>(
                    builder: (context, status) {
                      final online = status == ConnectionStatus.online;
                      return IgnorePointer(
                        ignoring: !online,
                        child: Opacity(
                          opacity: online ? 1 : 0.5,
                          child: CustomSearchBar(
                            hintText: online
                                ? 'Search projects, roles or stacks'
                                : 'Search needs a connection',
                            onChanged: cubit.updateSearch,
                            onFilterTap: () =>
                                showFilters(context, cubit, loaded),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 13),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filters.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 7),
                      itemBuilder: (_, i) => ChoiceChip(
                        label: Text(filters[i]),
                        selected: selectedTabIndex == i,
                        onSelected: (_) => cubit.selectTab(i),
                        selectedColor: AppColors.primaryColor,
                        backgroundColor: AppColors.whiteColor,
                        labelStyle: TextStyles.caption2.copyWith(
                          color: selectedTabIndex == i
                              ? Colors.white
                              : AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(
                          color: selectedTabIndex == i
                              ? AppColors.primaryColor
                              : AppColors.primaryColor.withValues(alpha: .15),
                        ),
                        shape: const StadiumBorder(),
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      Text(
                        '${visibleProjects.length} projects found',
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.blurcl,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Best match',
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : state is ExploreError
                        ? Center(child: Text(state.message))
                        : visibleProjects.isEmpty
                        ? const Center(child: Text('No projects found'))
                        : ListView.separated(
                            itemCount: visibleProjects.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 13),
                            itemBuilder: (context, index) {
                              final project = visibleProjects[index];
                              return ProjectCard(
                                project: project,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: cubit,
                                      child: ProjectDetailsScreen(
                                        project: project,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> showFilters(
    BuildContext context,
    ExploreCubit cubit,
    ExploreLoaded? loaded,
  ) async {
    final result = await showModalBottomSheet<ExploreFilterState>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => ProjectFiltersSheet(
        initialFilters: loaded?.filters ?? const ExploreFilterState(),
        totalMatchingCount: loaded?.visibleProjects.length ?? 0,
      ),
    );
    if (result != null) {
      cubit.applyFilters(result);
    }
  }
}
