
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

abstract class ProjectWorkspaceRepo {
  Stream<List<ProjectWorkspaceModel>> watchMyProjects(String userId);
}
