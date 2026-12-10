import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_overview_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_overview_repository.dart';

class WorkspaceOverviewRepositoryImpl implements WorkspaceOverviewRepository {
  final WorkspaceOverviewRemoteDataSource remoteDataSource;

  WorkspaceOverviewRepositoryImpl({
    WorkspaceOverviewRemoteDataSource? remoteDataSource,
  }) : remoteDataSource =
           remoteDataSource ?? WorkspaceOverviewRemoteDataSourceImpl();

  @override
  Stream<ProjectWorkspaceModel?> watchProject(String projectId) {
    return remoteDataSource.watchProject(projectId);
  }

  @override
  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId) {
    return remoteDataSource.watchProjectTasks(projectId);
  }

  @override
  Stream<int> watchPendingApplicationsCount(String projectId) {
    return remoteDataSource.watchPendingApplicationsCount(projectId);
  }

  @override
  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) {
    return remoteDataSource.getMemberProfiles(userIds);
  }
}
