import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';

class LeaderWorkspaceUsecases {
  final LeaderWorkspaceRepo repository;

  LeaderWorkspaceUsecases(this.repository);

  Stream<List<ProjectApplicationModel>> call({
    required String projectId,
  }) {
    return repository.getApplications(
      projectId: projectId,
    );
  }
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  }) {
    return repository.decideApplication(
      applicationId: applicationId,
      accepted: accepted,
      actorId: actorId,
    );
  }
}