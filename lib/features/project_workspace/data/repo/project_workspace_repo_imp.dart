
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';

class ProjectWorkspaceRepoImp implements ProjectWorkspaceRepo {
  final ProjectWorkspaceRemoteDatasources remoteDataSource;

  ProjectWorkspaceRepoImp({
    ProjectWorkspaceRemoteDatasources? remoteDataSource,
  }) : remoteDataSource =
            remoteDataSource ?? ProjectWorkspaceRemoteDatasources();

  @override
  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId) {
    return remoteDataSource.watchMyProjects(userId);
  }
}
