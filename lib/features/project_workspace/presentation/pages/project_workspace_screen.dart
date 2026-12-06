import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/repo/project_workspace_repo_imp.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';

import 'package:t2mna/features/project_workspace/presentation/cubit/project_workspace_cubit_cubit.dart';

import 'workspace_card.dart';

class ProjectWorkspaceScreen extends StatelessWidget {
  const ProjectWorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return BlocProvider(
      create: (context) {
        final repository = ProjectWorkspaceRepoImp();

        final useCase = ProjectWorkspaceUsecase(repository);

        final cubit = ProjectWorkspaceCubitCubit(useCase);

        // if (userId != null) {
        cubit.getMyProjects(userId);
        // }

        return cubit;
      },

      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,

        appBar: MainAppBar(
          title: 'Project Workspace',
          action: const Icon(Icons.settings),
          showLeading: false,
          centerTitle: false,
          onActionPressed: () {
            debugPrint('------------------ $userId');
            // Navigator.pushNamed(context, RouteNames.leaderWorkspace);
          },
        ),

        body: Padding(
          padding: EdgeInsets.all(AppDesign.padding),

          child: BlocBuilder<ProjectWorkspaceCubitCubit, ProjectWorkspaceCubitState>(
            builder: (context, state) {
              if (state is ProjectWorkspaceCubitLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is ProjectWorkspaceCubitError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.message, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          context
                              .read<ProjectWorkspaceCubitCubit>()
                              .getMyProjects(userId);
                          debugPrint('Retrying to fetch projects for userId: ${state.message}');
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              if (state is ProjectWorkspaceCubitSuccess) {
                final projects = state.projects;

                if (projects.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.separated(
                  itemCount: projects.length,

                  itemBuilder: (context, index) {
                    final project = projects[index];

                    return WorkspaceCard(
                      currentUserId: userId,
                      project: project,

                      onTap: () {
                        debugPrint(
                          'Fetching projects for userId: ${project.members[userId]?.userId}',
                        );
                        debugPrint(
                          'Project ID: ${project.id}, Project Name: ${project.requiredRoles}',
                        );
                        if (project.members[userId]?.role == 'leader') {
                          Navigator.pushNamed(
                            context,
                            RouteNames.leaderWorkspace,
                            arguments: project,
                          );
                          debugPrint(
                            'Navigating to Leader Workspace for project: ${project.projectName}, ${project.members}',
                          );
                        } else {
                          Navigator.pushNamed(
                            context,
                            RouteNames.developerWorkspace,
                            arguments: project,
                          );
                        }
                      },

                      onMorePressed: () {},
                    );
                  },

                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 15),
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }
}

Widget _buildEmptyState() {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 35),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: const Column(
      children: [
        Icon(
          Icons.work_outline_rounded,
          size: 55,
          color: AppColors.primaryColor,
        ),
        SizedBox(height: 15),
        Text(
          'No Projects Found',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.purple500,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'You haven’t joined any projects yet.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF81758F), fontSize: 13),
        ),
      ],
    ),
  );
}
