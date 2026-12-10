import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_overview_repository.dart';

class WatchWorkspaceOverviewUseCase {
  final WorkspaceOverviewRepository _repository;

  const WatchWorkspaceOverviewUseCase(this._repository);

  Stream<ProjectWorkspaceModel?> watchProject(String projectId) {
    return _repository.watchProject(projectId);
  }

  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId) {
    return _repository.watchProjectTasks(projectId);
  }

  Stream<int> watchPendingApplicationsCount(String projectId) {
    return _repository.watchPendingApplicationsCount(projectId);
  }

  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) {
    return _repository.getMemberProfiles(userIds);
  }
}
