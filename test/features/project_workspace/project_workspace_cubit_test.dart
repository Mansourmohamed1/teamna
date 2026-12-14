import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/project_workspace_cubit_cubit.dart';

class _WorkspaceRepository implements ProjectWorkspaceRepo {
  final projects = StreamController<List<ProjectWorkspaceModel>>.broadcast();

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) async => const {};

  @override
  Future<Map<String, WorkspaceProjectTaskStats>> getProjectsTaskStats(
    List<String> projectIds,
  ) async => const {};

  @override
  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId) =>
      projects.stream;
}

void main() {
  test('an empty successful project stream exits loading', () async {
    final repository = _WorkspaceRepository();
    final cubit = ProjectWorkspaceCubitCubit(
      ProjectWorkspaceUsecase(repository),
    );
    addTearDown(() async {
      await cubit.close();
      await repository.projects.close();
    });

    cubit.watchMyProjects('new_user');
    expect(cubit.state, isA<ProjectWorkspaceCubitLoading>());

    repository.projects.add(const []);
    await Future<void>.delayed(Duration.zero);

    final state = cubit.state;
    expect(state, isA<ProjectWorkspaceCubitSuccess>());
    expect((state as ProjectWorkspaceCubitSuccess).projects, isEmpty);
  });
}
