import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';

abstract class WorkspaceOverviewRepository {
  Stream<ProjectWorkspaceModel?> watchProject(String projectId);
  Stream<List<WorkspaceTaskModel>> watchProjectTasks(String projectId);
  Stream<int> watchPendingApplicationsCount(String projectId);
  Future<Map<String, UserProfileModel>> getMemberProfiles(List<String> userIds);
}
