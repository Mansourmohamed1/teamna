import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

abstract class ProjectWorkspaceRepo {
  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId);
  Future<Map<String, UserProfileModel>> getMemberProfiles(List<String> userIds);
  Future<Map<String, WorkspaceProjectTaskStats>> getProjectsTaskStats(
    List<String> projectIds,
  );
}
