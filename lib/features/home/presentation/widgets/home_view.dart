import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_screen.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';
import 'package:t2mna/features/home/presentation/views/draft_projects_screen.dart';
import 'package:t2mna/features/home/presentation/widgets/home_banner.dart';
import 'package:t2mna/features/home/presentation/widgets/home_header.dart';
import 'package:t2mna/features/home/presentation/widgets/homecontainer.dart';
import 'package:t2mna/features/home/presentation/widgets/recommended_proj_card.dart';

import '../../../main/main_screen.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  static const emptySummary = HomeSummaryEntity(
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
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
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
            : (cubit.lastSummary ?? emptySummary);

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
                        photoUrl: summary.userPhotoUrl,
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
                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MainScreen(initialIndex: 2),
                                ),
                              ),
                              child: Homecontainer(
                                color: AppColors.primaryColor,
                                path: AppAssets.peopleSvg,
                                number: summary.activeProjectsCount,
                                title: 'Active projects',
                              ),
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
                            child: RecommendedProjectCard(project: project),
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