import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';

class ProjectWorkspaceRepoImp implements ProjectWorkspaceRepo {
  @override
  Future<List<ProjectWorkspaceModel>> getMyProjects(String userId) {
    return ProjectWorkspaceRemoteDatasources()
        .getMyProjects(userId);
  }
}