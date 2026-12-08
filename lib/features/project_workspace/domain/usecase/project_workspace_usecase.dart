
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/repo/project_workspace_repo.dart';

class ProjectWorkspaceUsecase {
  final ProjectWorkspaceRepo repository;

  ProjectWorkspaceUsecase(this.repository);

  Stream<List<ProjectWorkspaceModel>> call(String userId) {
    return repository.watchMyProjects(userId);
  }
}
