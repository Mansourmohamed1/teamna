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
  Future<void> transferProjectOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
  }) => _repository.transferProjectOwnership(
    projectId: projectId,
    targetUid: targetUid,
    idempotencyKey: idempotencyKey,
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
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  }) => _repository.createProjectInvitation(
    projectId: projectId,
    actorId: actorId,
    roleTitle: roleTitle,
    roleId: roleId,
    invitationType: invitationType,
    maxUses: maxUses,
    expiresInDays: expiresInDays,
    idempotencyKey: idempotencyKey,
  );

  Future<void> revokeProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) => _repository.revokeProjectInvitation(
    projectId: projectId,
    inviteId: inviteId,
    actorId: actorId,
  );
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) => _repository.acceptProjectInvitation(
    projectId: projectId,
    inviteId: inviteId,
    actorId: actorId,
  );

  Future<void> upsertRequiredRole({
    required String projectId,
    required String actorId,
    String? roleId,
    required String title,
    required String subtitle,
    required String category,
    required int totalSeats,
    String? trackId,
    List<String> skills = const [],
    List<Map<String, dynamic>>? skillRequirements,
  }) => _repository.upsertRequiredRole(
    projectId: projectId,
    actorId: actorId,
    roleId: roleId,
    title: title,
    subtitle: subtitle,
    category: category,
    totalSeats: totalSeats,
    trackId: trackId,
    skills: skills,
    skillRequirements: skillRequirements,
  );

  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  }) => _repository.deleteRequiredRole(
    projectId: projectId,
    actorId: actorId,
    roleId: roleId,
  );

  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) => _repository.addProjectTrack(
    projectId: projectId,
    actorId: actorId,
    trackId: trackId,
  );

  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) => _repository.removeProjectTrack(
    projectId: projectId,
    actorId: actorId,
    trackId: trackId,
  );
}
