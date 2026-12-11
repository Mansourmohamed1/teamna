import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';

class ProjectWorkspaceUsecase {
  final ProjectWorkspaceRepo projectWorkspaceRepo;

  ProjectWorkspaceUsecase(this.projectWorkspaceRepo);

  Stream<List<ProjectWorkspaceModel>> call(String userId) {
    return projectWorkspaceRepo.watchMyProjects(userId);
  }

  Future<Map<String, UserProfileModel>> getMemberProfiles(
    List<String> userIds,
  ) {
    return projectWorkspaceRepo.getMemberProfiles(userIds);
  }

  Future<Map<String, WorkspaceProjectTaskStats>> getProjectsTaskStats(
    List<String> projectIds,
  ) {
    return projectWorkspaceRepo.getProjectsTaskStats(projectIds);
  }
}
