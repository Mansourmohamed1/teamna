import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/widgets/home_application_card.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class MyApplicationsScreen extends StatefulWidget {
  const MyApplicationsScreen({
    super.key,
    required this.onApplicationTap,
    this.initialFilter = HomeApplicationFilter.all,
  });

  final ValueChanged<HomeApplicationItem> onApplicationTap;
  final HomeApplicationFilter initialFilter;

  @override
  State<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends State<MyApplicationsScreen> {
  final _searchController = TextEditingController();
  late HomeApplicationFilter _filter;
  String _query = '';
  int _pageSize = 15;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.primaryColor),
        title: Text(
          'My Applications',
          style: TextStyles.subtitle.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: TeamnaHomeBackground(
        child: MainAppBarContent(
          toolbarHeight: kToolbarHeight,
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              final cubit = context.read<HomeCubit>();
              final summary = state is HomeLoaded
                  ? state.summary
                  : cubit.lastSummary;
              if (summary == null) {
                return const WorkspaceLoadingSkeleton();
              }

              final stats = summary.applicationStats;
              final q = _query.trim().toLowerCase();
              final filtered = summary.applications.where((app) {
                if (_filter == HomeApplicationFilter.pending &&
                    app.status != HomeApplicationStatus.pending) {
                  return false;
                }
                if (_filter == HomeApplicationFilter.accepted &&
                    app.status != HomeApplicationStatus.accepted) {
                  return false;
                }
                if (_filter == HomeApplicationFilter.rejected &&
                    app.status != HomeApplicationStatus.rejected) {
                  return false;
                }
                if (q.isEmpty) return true;
                return [
                  app.projectName,
                  app.roleTitle,
                  app.projectDomain,
                  app.statusLabel,
                ].join(' ').toLowerCase().contains(q);
              }).toList();

              final paged = filtered.take(_pageSize).toList();
              final hasMore = filtered.length > paged.length;

              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesign.padding,
                    ),
                    child: WorkspaceSearchField(
                      controller: _searchController,
                      query: _query,
                      hintText: 'Search project, role, or status...',
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  WorkspaceFilterPillBar<HomeApplicationFilter>(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesign.padding,
                    ),
                    selectedValue: _filter,
                    onSelected: (value) => setState(() => _filter = value),
                    items: [
                      WorkspaceFilterItem(
                        value: HomeApplicationFilter.all,
                        label: 'All',
                        count: stats.total,
                      ),
                      WorkspaceFilterItem(
                        value: HomeApplicationFilter.pending,
                        label: 'Pending',
                        count: stats.pending,
                      ),
                      WorkspaceFilterItem(
                        value: HomeApplicationFilter.accepted,
                        label: 'Accepted',
                        count: stats.accepted,
                      ),
                      WorkspaceFilterItem(
                        value: HomeApplicationFilter.rejected,
                        label: 'Rejected',
                        count: stats.rejected,
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Expanded(
                    child: paged.isEmpty
                        ? ListView(
                            padding: EdgeInsets.all(AppDesign.padding),
                            children: [
                              SizedBox(height: 32.h),
                              WorkspaceEmptyState(
                                icon: Icons.inbox_outlined,
                                title: 'No Matching Applications',
                                subtitle: 'Try adjusting your search or status filter.',
                                actionLabel: 'Reset Filter',
                                onAction: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                    _filter = HomeApplicationFilter.all;
                                  });
                                },
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              AppDesign.padding,
                              4.h,
                              AppDesign.padding,
                              28.h,
                            ),
                            itemCount: paged.length + (hasMore ? 1 : 0),
                            separatorBuilder: (_, _) => SizedBox(height: 12.h),
                            itemBuilder: (context, index) {
                              if (index == paged.length) {
                                return Center(
                                  child: TextButton(
                                    onPressed: () =>
                                        setState(() => _pageSize += 15),
                                    child: Text(
                                      'Load more (${filtered.length - paged.length} remaining)',
                                      style: TextStyles.caption.copyWith(
                                        fontFamily: AppFonts.Poppins,
                                        color: AppColors.primaryColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final item = paged[index];
                              return HomeApplicationCard(
                                application: item,
                                onTap: () => widget.onApplicationTap(item),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
