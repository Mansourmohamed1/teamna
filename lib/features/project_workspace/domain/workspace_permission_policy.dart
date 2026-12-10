import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';

class WorkspacePermissionPolicy {
  const WorkspacePermissionPolicy._();

  static bool isPrimaryLeader(ProjectWorkspaceModel project, String userId) =>
      project.createdByUserId == userId;

  static bool can(
    ProjectWorkspaceModel project,
    ProjectMemberProfile? member,
    String userId,
    WorkspacePermission permission,
  ) {
    if (isPrimaryLeader(project, userId) || member?.isLeader == true)
      return true;
    return member?.isCoLeader == true &&
        (member?.permissions[permission.name] ?? false);
  }
}
