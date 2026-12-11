import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';

class WorkspaceManagementUseCases {
  const WorkspaceManagementUseCases(this._repository);
  final WorkspaceManagementRepository _repository;
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId) =>
      _repository.watchMembers(projectId);
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId) =>
      _repository.watchApplications(projectId);
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId) =>
      _repository.watchHandoffs(projectId);
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  }) => _repository.updateProject(projectId, changes, actorId: actorId);
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  }) => _repository.updateMemberLeadership(
    projectId: projectId,
    actorId: actorId,
    memberId: memberId,
    leadershipRole: leadershipRole,
    permissions: permissions,
  );
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) => _repository.removeMember(
    projectId: projectId,
    actorId: actorId,
    memberId: memberId,
  );
  Future<String> createHandoff(WorkspaceHandoff handoff) =>
      _repository.createHandoff(handoff);
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  }) => _repository.respondToHandoff(
    projectId: projectId,
    handoffId: handoffId,
    actorId: actorId,
    status: status,
    reason: reason,
  );
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) => _repository.completeLeave(
    projectId: projectId,
    handoffId: handoffId,
    actorId: actorId,
  );
}
