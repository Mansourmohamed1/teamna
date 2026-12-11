import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_details_screen.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_screen.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
import 'package:t2mna/features/home/presentation/views/draft_projects_screen.dart';
import 'package:t2mna/features/home/presentation/views/my_applications_screen.dart';
import 'package:t2mna/features/home/presentation/widgets/continue_journey_section.dart';
import 'package:t2mna/features/home/presentation/widgets/featured_projects_section.dart';
import 'package:t2mna/features/home/presentation/widgets/home_applications_section.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';
import 'package:t2mna/features/home/presentation/widgets/home_drafts_strip.dart';
import 'package:t2mna/features/home/presentation/widgets/home_header.dart';
import 'package:t2mna/features/home/presentation/widgets/home_recent_activity_section.dart';
import 'package:t2mna/features/home/presentation/widgets/home_skeleton.dart';
import 'package:t2mna/features/home/presentation/widgets/home_updates_sheet.dart';
import 'package:t2mna/features/home/presentation/widgets/next_move_section.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/project_workspace_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_states.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_detail_screen.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    this.onNavigateToExplore,
    this.onNavigateToWorkspace,
    this.onOpenFeaturedProject,
  });

  final VoidCallback? onNavigateToExplore;
  final VoidCallback? onNavigateToWorkspace;
  final ValueChanged<HomeProjectEntity>? onOpenFeaturedProject;

  void _openExplore(BuildContext context) {
    if (onNavigateToExplore != null) {
      onNavigateToExplore!();
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ProjectScreen()));
  }

  void _openWorkspaces(BuildContext context) {
    if (onNavigateToWorkspace != null) {
      onNavigateToWorkspace!();
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ProjectWorkspaceScreen()));
  }

  void _openFeaturedProject(BuildContext context, HomeProjectEntity project) {
    if (onOpenFeaturedProject != null) {
      onOpenFeaturedProject!(project);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => getIt<ExploreCubit>(),
          child: ProjectDetailsScreen(
            project: project.toExploreProjectEntity(),
          ),
        ),
      ),
    );
  }

  void _openApplicationDetails(
    BuildContext context,
    HomeApplicationItem application,
  ) {
    Navigator.of(context).pushNamed(
      RouteNames.applicationDetails,
      arguments: ApplicationDetailsArguments(
        applicationId: application.id,
        initialApplication: application,
      ),
    );
  }

  void _openProjectWorkspace(
    BuildContext context,
    ProjectWorkspaceModel project,
    bool isLeader,
  ) {
    Navigator.of(context).pushNamed(
      isLeader ? RouteNames.leaderWorkspace : RouteNames.developerWorkspace,
      arguments: project,
    );
  }

  void _openNextAction(BuildContext context, HomeNextActionItem item) {
    if (item.applicationItem != null) {
      _openApplicationDetails(context, item.applicationItem!);
      return;
    }
    if (item.task != null && item.projectWorkspace != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TaskDetailScreen(
            project: item.projectWorkspace!,
            task: item.task!,
            canManage: item.isLeaderForProject,
          ),
        ),
      );
      return;
    }
    if (item.projectWorkspace != null) {
      _openProjectWorkspace(
        context,
        item.projectWorkspace!,
        item.isLeaderForProject,
      );
      return;
    }
    if (item.draftProject != null) {
      final cubit = context.read<HomeCubit>();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: const DraftProjectsScreen(),
          ),
        ),
      );
    }
  }

  void _openActivityEvent(BuildContext context, HomeActivityEvent event) {
    if (event.applicationItem != null) {
      _openApplicationDetails(context, event.applicationItem!);
      return;
    }
    if (event.task != null && event.projectWorkspace != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TaskDetailScreen(
            project: event.projectWorkspace!,
            task: event.task!,
            canManage: event.isLeaderForProject,
          ),
        ),
      );
      return;
    }
    if (event.projectWorkspace != null) {
      _openProjectWorkspace(
        context,
        event.projectWorkspace!,
        event.isLeaderForProject,
      );
    }
  }

  void _openUpdatesSheet(BuildContext context, HomeSummaryEntity summary) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => HomeUpdatesSheet(
        summary: summary,
        onActionTap: (action) => _openNextAction(context, action),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDesign.padding;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: Stack(
        children: [
          Image.asset(
            AppAssets.background,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
          SafeArea(
            bottom: false,
            child: BlocBuilder<HomeCubit, HomeState>(
              builder: (context, state) {
                final cubit = context.read<HomeCubit>();
          
                if (state is HomeInitial || state is HomeLoading) {
                  return const HomeSkeleton();
                }
          
                if (state is HomeError && state.previousSummary == null) {
                  return RefreshIndicator(
                    color: AppColors.primaryColor,
                    onRefresh: cubit.refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.all(horizontalPad),
                      children: [
                        SizedBox(height: 60.h),
                        WorkspaceErrorState(
                          title: 'Could Not Load Home',
                          message: state.message,
                          onRetry: () => cubit.loadHomeData(),
                        ),
                      ],
                    ),
                  );
                }
          
                final loadedState = state is HomeLoaded ? state : null;
                final summary = loadedState != null
                    ? loadedState.summary
                    : (state as HomeError).previousSummary!;
                final selectedFilter = loadedState != null
                    ? loadedState.applicationFilter
                    : HomeApplicationFilter.all;
                final filteredApps = loadedState != null
                    ? loadedState.filteredApplications
                    : summary.applications;
                final activityLimit = loadedState?.activityLimit ?? 5;
                final inlineErrorBanner = state is HomeError
                    ? state.message
                    : null;
          
                if (!summary.isSignedIn) {
                  return Padding(
                    padding: EdgeInsets.all(horizontalPad),
                    child: Center(
                      child: WorkspaceEmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: 'Sign in to view your Home',
                        subtitle: 'Log in to discover opportunities, track your applications, and continue working.',
                        actionLabel: 'Go to Login',
                        onAction: () =>
                            Navigator.of(context)
                                .pushReplacementNamed(RouteNames.login),
                      ),
                    ),
                  );
                }
          
                return RefreshIndicator(
                  color: AppColors.primaryColor,
                  backgroundColor: AppColors.whiteColor,
                  onRefresh: cubit.refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(top: 12.h, bottom: 118.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                          ),
                          child: HomeHeader(
                            userName: summary.userName,
                            initials: summary.userInitials,
                            photoUrl: summary.userPhotoUrl,
                            contextualSubtitle: summary.contextualSubtitle,
                            attentionCount: summary.whatsNextItems.length,
                            onNotificationTap: () =>
                                _openUpdatesSheet(context, summary),
                          ),
                        ),
                        if (inlineErrorBanner != null) ...[
                          SizedBox(height: 12.h),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPad,
                            ),
                            child: _InlineRetryBanner(
                              message: inlineErrorBanner,
                              onRetry: () =>
                                  cubit.loadHomeData(showLoadingIfEmpty: false),
                            ),
                          ),
                        ],
                        SizedBox(height: 22.h),
                        FeaturedProjectsSection(
                              projects: summary.featuredProjects,
                              errorMessage:
                                  summary.sectionErrors.featuredProjectsError,
                              onRetry: () =>
                                  cubit.loadHomeData(showLoadingIfEmpty: false),
                              onExploreAll: () => _openExplore(context),
                              onViewProject: (project) =>
                                  _openFeaturedProject(context, project),
                            )
                            .animate()
                            .fadeIn(duration: 260.ms)
                            .slideY(begin: 0.02, end: 0),
                        SizedBox(height: 26.h),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              HomeApplicationsSection(
                                stats: summary.applicationStats,
                                applications: filteredApps,
                                selectedFilter: selectedFilter,
                                onSelectFilter: cubit.selectApplicationFilter,
                                errorMessage:
                                    summary.sectionErrors.applicationsError,
                                onRetry: () =>
                                    cubit.loadHomeData(showLoadingIfEmpty: false),
                                onExploreTap: () => _openExplore(context),
                                onApplicationTap: (app) =>
                                    _openApplicationDetails(context, app),
                                onViewAllTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: cubit,
                                      child: MyApplicationsScreen(
                                        initialFilter: selectedFilter,
                                        onApplicationTap: (app) =>
                                            _openApplicationDetails(context, app),
                                      ),
                                    ),
                                  ),
                                ),
                              ).animate().fadeIn(delay: 50.ms, duration: 240.ms),
                              SizedBox(height: 26.h),
                              ContinueJourneySection(
                                activeProjects: summary.activeProjects,
                                errorMessage: summary.sectionErrors.projectsError,
                                onRetry: () =>
                                    cubit.loadHomeData(showLoadingIfEmpty: false),
                                onExploreProjects: () => _openExplore(context),
                                onViewAllWorkspaces: () =>
                                    _openWorkspaces(context),
                                onOpenWorkspace: (item) => _openProjectWorkspace(
                                  context,
                                  item.workspace,
                                  item.isLeader,
                                ),
                              ).animate().fadeIn(delay: 90.ms, duration: 240.ms),
                              SizedBox(height: 26.h),
                              NextMoveSection(
                                items: summary.whatsNextItems,
                                onActionTap: (item) =>
                                    _openNextAction(context, item),
                              ).animate().fadeIn(delay: 120.ms, duration: 240.ms),
                              if (summary.recentActivities.isNotEmpty) ...[
                                SizedBox(height: 26.h),
                                HomeRecentActivitySection(
                                  activities: summary.recentActivities,
                                  activityLimit: activityLimit,
                                  onShowMore: cubit.showMoreActivities,
                                  onEventTap: (event) =>
                                      _openActivityEvent(context, event),
                                ).animate().fadeIn(
                                  delay: 150.ms,
                                  duration: 240.ms,
                                ),
                              ],
                              if (summary.draftProjects.isNotEmpty) ...[
                                SizedBox(height: 22.h),
                                HomeDraftsStrip(
                                  draftCount: summary.draftProjects.length,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider.value(
                                        value: cubit,
                                        child: const DraftProjectsScreen(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineRetryBanner extends StatelessWidget {
  const _InlineRetryBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: HomeDesignTokens.amberBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: HomeDesignTokens.amberBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 16.sp,
            color: HomeDesignTokens.amberText,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: HomeDesignTokens.amberText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
