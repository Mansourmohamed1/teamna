import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';

import 'package:t2mna/features/project_workspace/data/repo/project_workspace_repo_imp.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/project_workspace_cubit_cubit.dart';

import 'workspace_card.dart';

class ProjectWorkspaceScreen extends StatefulWidget {
  const ProjectWorkspaceScreen({super.key});

  @override
  State<ProjectWorkspaceScreen> createState() => ProjectWorkspaceScreenState();
}

class ProjectWorkspaceScreenState extends State<ProjectWorkspaceScreen> {
  late final ProjectWorkspaceCubitCubit _cubit;
  String? _userId;

  @override
  void initState() {
    super.initState();

    _userId = FirebaseAuth.instance.currentUser?.uid;

    final repository = ProjectWorkspaceRepoImp();
    final useCase = ProjectWorkspaceUsecase(repository);

    _cubit = ProjectWorkspaceCubitCubit(useCase);

    // Initial loading
    if (_userId != null) {
      refresh();
    }
  }

  // Call this method whenever the user opens the Workspace tab.
  void refresh() {
    final userId = _userId;

    if (userId == null) return;

    _cubit.watchMyProjects(userId);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: MainAppBar(
          title: 'Project Workspace',
          action: const Icon(Icons.settings),
          showLeading: false,
          centerTitle: false,
          onActionPressed: () {
            debugPrint('Workspace User ID: $_userId');
          },
        ),
        body: Padding(
          padding: EdgeInsets.all(AppDesign.padding),
          child: _userId == null
              ? const Center(child: Text('Please login to view your projects'))
              : BlocBuilder<
                  ProjectWorkspaceCubitCubit,
                  ProjectWorkspaceCubitState
                >(
                  builder: (context, state) {
                    if (state is ProjectWorkspaceCubitLoading) {
                      return _buildSkeleton();
                    }

                    if (state is ProjectWorkspaceCubitError) {
                      return _buildError(state.message);
                    }

                    if (state is ProjectWorkspaceCubitSuccess) {
                      final projects = state.projects;

                      if (projects.isEmpty) {
                        return _buildEmptyState();
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.only(bottom: 70),
                        itemCount: projects.length,
                        itemBuilder: (context, index) {
                          final project = projects[index];

                          return WorkspaceCard(
                            currentUserId: _userId!,
                            project: project,
                            onTap: () async {
                              final membership = project.members[_userId!];
                              final isLeader =
                                  project.createdByUserId == _userId ||
                                  membership?.role == 'leader' ||
                                  membership?.leadershipRole == 'leader' ||
                                  membership?.leadershipRole == 'coLeader';

                              await Navigator.pushNamed(
                                context,
                                isLeader
                                    ? RouteNames.leaderWorkspace
                                    : RouteNames.developerWorkspace,
                                arguments: project,
                              );
                            },
                            onMorePressed: () {
                              Navigator.pushNamed(
                                context,
                                RouteNames.taskBoard,
                                arguments: project,
                              );
                            },
                          );
                        },
                        separatorBuilder: (_, __) => const SizedBox(height: 15),
                      );
                    }

                    return const SizedBox.shrink();
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        itemCount: 3,
        itemBuilder: (_, __) => const _WorkspaceCardSkeleton(),
        separatorBuilder: (_, __) => const SizedBox(height: 15),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 45,
            color: AppColors.primaryColor,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: refresh, child: const Text('Retry')),
        ],
      ),
    );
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
        mainAxisSize: MainAxisSize.min,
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
}

class _WorkspaceCardSkeleton extends StatelessWidget {
  const _WorkspaceCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(radius: 23, child: Icon(Icons.work)),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Project Name Placeholder',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 6),
                    Text('Project Domain'),
                  ],
                ),
              ),
              Icon(Icons.more_horiz),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'This is a placeholder description for the project workspace.',
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(Icons.people_outline),
              SizedBox(width: 6),
              Text('Members Placeholder'),
              Spacer(),
              Icon(Icons.access_time),
              SizedBox(width: 6),
              Text('Duration'),
            ],
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Text('Flutter'),
              SizedBox(width: 8),
              Text('Firebase'),
              SizedBox(width: 8),
              Text('Backend'),
            ],
          ),
        ],
      ),
    );
  }
}
