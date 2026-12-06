import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

abstract class ProjectWorkspaceRepo {
  Future<List<ProjectWorkspaceModel>> getMyProjects(String userId);
}