import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';

class ProjectWorkspaceRepoImp implements ProjectWorkspaceRepo {
  final ProjectWorkspaceRemoteDatasources remoteDataSource;

  ProjectWorkspaceRepoImp({ProjectWorkspaceRemoteDatasources? remoteDataSource})
    : remoteDataSource =
          remoteDataSource ?? ProjectWorkspaceRemoteDatasources();

  @override
  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId) {
    return remoteDataSource.watchMyProjects(userId);
  }

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) {
    return remoteDataSource.getMemberProfiles(userIds);
  }

  @override
  Future<Map<String, WorkspaceProjectTaskStats>> getProjectsTaskStats(
    List<String> projectIds,
  ) {
    return remoteDataSource.getProjectsTaskStats(projectIds);
  }
}
