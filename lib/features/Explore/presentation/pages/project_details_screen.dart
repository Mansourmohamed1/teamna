import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_state.dart';
import 'package:t2mna/features/Explore/presentation/pages/apply_project_screen.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_details_tag.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_leader_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_open_role_card.dart';

class ProjectDetailsScreen extends StatelessWidget {
  final ExploreProjectEntity project;

  const ProjectDetailsScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExploreCubit>();

    final firstOpenRole = project.openRoles.firstWhere(
      (r) => !r.filled,
      orElse: () => project.openRoles.isNotEmpty
          ? project.openRoles.first
          : ExploreRoleEntity(
              title: 'Team Member',
              commitment: project.commitment,
            ),
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: const MainAppBar(title: 'Project Details'),
      body: Padding(
        padding: EdgeInsets.all(AppDesign.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 7,
              children: [
                ProjectDetailsTag(
                  text: project.category,
                  backgroundColor: AppColors.primaryColor.withValues(alpha: .1),
                  foregroundColor: AppColors.primaryColor,
                ),
                ProjectDetailsTag(
                  text: project.stage,
                  backgroundColor: const Color(0xFFFFE6D1),
                  foregroundColor: AppColors.orangeColor,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              project.title,
              style: TextStyles.headline1.copyWith(
                color: AppColors.blackColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              project.description,
              style: TextStyles.body.copyWith(
                color: AppColors.greyColor,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            ProjectLeaderCard(
              leaderName: project.leader,
              commitment: project.commitment,
              verified: project.verified,
            ),
            if (project.stack.isNotEmpty) ...[
              const SizedBox(height: 18),
              sectionTitle('Tech stack'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: project.stack
                    .map(
                      (s) => ProjectDetailsTag(
                        text: s,
                        backgroundColor: AppColors.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 18),
            sectionTitle('Open roles'),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: project.openRoles.length,
                separatorBuilder: (_, _) => const SizedBox(height: 9),
                itemBuilder: (context, i) {
                  final role = project.openRoles[i];
                  return ProjectOpenRoleCard(
                    role: role,
                    onApplyTap: () => navigateToApply(context, cubit, role),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            AppDesign.padding,
            12,
            AppDesign.padding,
            12,
          ),
          decoration: BoxDecoration(
            color: AppColors.backgroundColor,
            border: Border(
              top: BorderSide(
                color: AppColors.primaryColor.withValues(alpha: .08),
              ),
            ),
          ),
          child: AppButton(
            backgroundColor: AppColors.orangeColor,
            foregroundColor: AppColors.whiteColor,
            textStyle: TextStyles.body.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            text: 'Apply to join',
            onPressed: () => navigateToApply(context, cubit, firstOpenRole),
          ),
        ),
      ),
    );
  }

  void navigateToApply(
    BuildContext context,
    ExploreCubit cubit,
    ExploreRoleEntity role,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ApplyProjectScreen(project: project, role: role),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) => Text(
    title,
    style: TextStyles.body.copyWith(
      color: AppColors.blackColor,
      fontWeight: FontWeight.w700,
    ),
  );
}

/// Resolves a project through Explore before rendering [ProjectDetailsScreen].
/// Home uses this entry point so its lightweight card preview never becomes the
/// source of truth for application or project-detail flows.
class ExploreProjectDetailsLoader extends StatefulWidget {
  const ExploreProjectDetailsLoader({super.key, required this.projectId});

  final String projectId;

  @override
  State<ExploreProjectDetailsLoader> createState() =>
      _ExploreProjectDetailsLoaderState();
}

class _ExploreProjectDetailsLoaderState
    extends State<ExploreProjectDetailsLoader> {
  @override
  void initState() {
    super.initState();
    context.read<ExploreCubit>().startWatchingProjects();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ExploreCubit, ExploreState>(
      builder: (context, state) {
        if (state is ExploreLoading || state is ExploreInitial) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state is ExploreError) {
          return Scaffold(
            appBar: const MainAppBar(title: 'Project Details'),
            body: Center(child: Text(state.message)),
          );
        }
        final loaded = state as ExploreLoaded;
        final matches = loaded.allProjects
            .where((p) => p.id == widget.projectId)
            .toList();
        final project = matches.isEmpty ? null : matches.first;
        if (project == null) {
          return const Scaffold(
            body: Center(child: Text('This project is no longer available.')),
          );
        }
        return ProjectDetailsScreen(project: project);
      },
    );
  }
}
