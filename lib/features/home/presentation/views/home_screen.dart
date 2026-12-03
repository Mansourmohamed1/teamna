import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/projects/presentation/pages/project_screen.dart';

import '../widgets/home_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/homecontainer.dart';
import 'draft_projects_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<HomeCubit>()..loadHomeData(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  static const _emptySummary = HomeSummaryEntity(
    userName: 'Developer',
    userInitials: 'D',
    activeProjectsCount: 0,
    pendingInvitesCount: 0,
    openTasksCount: 0,
    draftProjectsCount: 0,
    matchingProjectsCount: 0,
    userStack: [],
    recommendedProjects: [],
    draftProjects: [],
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<HomeCubit, HomeState>(
      listener: (context, state) {
        if (state is HomeError) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      builder: (context, state) {
        final cubit = context.read<HomeCubit>();
        final isLoading = state is HomeLoading || state is HomeInitial;
        final summary = state is HomeLoaded
            ? state.summary
            : (cubit.lastSummary ?? _emptySummary);

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                cubit.loadHomeData();
              },
              child: Skeletonizer(
                enabled: isLoading,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppDesign.padding,
                    12,
                    AppDesign.padding,
                    90,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HomeHeader(
                        userName: summary.userName,
                        initials: summary.userInitials,
                      ),
                      const SizedBox(height: 18),
                      HomeBanner(
                        matchingCount: summary.matchingProjectsCount,
                        userStack: summary.userStack,
                        onSeeMatches: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProjectScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Homecontainer(
                              color: AppColors.primaryColor,
                              path: AppAssets.peopleSvg,
                              number: summary.activeProjectsCount,
                              title: 'Active projects',
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: cubit,
                                    child: const DraftProjectsScreen(),
                                  ),
                                ),
                              ),
                              child: Homecontainer(
                                color: AppColors.purple500,
                                path: AppAssets.projectSvg,
                                number: summary.draftProjectsCount,
                                title: 'Draft projects',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: Homecontainer(
                              number: summary.pendingInvitesCount,
                              color: AppColors.orangeColor,
                              path: AppAssets.projectSvg,
                              title: 'Pending invites',
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Homecontainer(
                              number: summary.openTasksCount,
                              color: AppColors.greenColor,
                              path: AppAssets.eventSvg,
                              title: 'Open tasks',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Text(
                            'Recommended for you',
                            style: TextStyles.subtitle.copyWith(
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProjectScreen(),
                              ),
                            ),
                            child: Text(
                              'See all',
                              style: TextStyles.caption2.copyWith(
                                color: AppColors.orangeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (summary.recommendedProjects.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.bordercl),
                          ),
                          child: Text(
                            'No published projects yet. Create one to get started!',
                            textAlign: TextAlign.center,
                            style: TextStyles.caption2.copyWith(
                              color: AppColors.lightPrimaryColor,
                            ),
                          ),
                        )
                      else
                        ...summary.recommendedProjects.map(
                          (project) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _RecommendedProjectCard(project: project),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecommendedProjectCard extends StatelessWidget {
  final HomeProjectEntity project;

  const _RecommendedProjectCard({required this.project});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.bordercl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project.projectName,
                  style: TextStyles.body.copyWith(
                    color: AppColors.blackColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.purple500.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  project.domainId.isEmpty ? 'General' : project.domainId,
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (project.problemStatement.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              project.problemStatement,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.caption2.copyWith(
                color: AppColors.lightPrimaryColor,
                height: 1.4,
              ),
            ),
          ],
          if (project.techStack.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: project.techStack
                  .take(4)
                  .map(
                    (tech) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tech,
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.blackColor,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${project.totalOpenSeats} open seats',
                style: TextStyles.caption2.copyWith(
                  color: AppColors.orangeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${project.hoursPerWeek} · ${project.duration}',
                style: TextStyles.caption2.copyWith(color: AppColors.blurcl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}