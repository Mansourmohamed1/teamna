import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_management_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_management_repository.dart';

class WorkspaceManagementRepositoryImpl
    implements WorkspaceManagementRepository {
  WorkspaceManagementRepositoryImpl({
    WorkspaceManagementRemoteDataSource? remote,
  }) : _remote = remote ?? WorkspaceManagementRemoteDataSourceImpl();
  final WorkspaceManagementRemoteDataSource _remote;
  @override
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId) =>
      _remote.watchMembers(projectId);
  @override
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId) =>
      _remote.watchApplications(projectId);
  @override
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId) =>
      _remote.watchHandoffs(projectId);
  @override
  Future<void> updateProject(
    String id,
    Map<String, dynamic> changes, {
    String? actorId,
  }) => _remote.updateProject(id, changes, actorId: actorId);
  @override
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  }) => _remote.updateMemberLeadership(
    projectId: projectId,
    actorId: actorId,
    memberId: memberId,
    leadershipRole: leadershipRole,
    permissions: permissions,
  );
  @override
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) => _remote.removeMember(
    projectId: projectId,
    actorId: actorId,
    memberId: memberId,
  );
  @override
  Future<void> transferProjectOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
  }) => _remote.transferProjectOwnership(
    projectId: projectId,
    targetUid: targetUid,
    idempotencyKey: idempotencyKey,
  );
  @override
  Future<String> createHandoff(WorkspaceHandoff handoff) =>
      _remote.createHandoff(handoff);
  @override
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  }) => _remote.respondToHandoff(
    projectId: projectId,
    handoffId: handoffId,
    actorId: actorId,
    status: status,
    reason: reason,
  );
  @override
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) => _remote.completeLeave(
    projectId: projectId,
    handoffId: handoffId,
    actorId: actorId,
  );
  @override
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  }) => _remote.createProjectInvitation(
    projectId: projectId,
    actorId: actorId,
    roleTitle: roleTitle,
    roleId: roleId,
    invitationType: invitationType,
    maxUses: maxUses,
    expiresInDays: expiresInDays,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<void> revokeProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) => _remote.revokeProjectInvitation(
    projectId: projectId,
    inviteId: inviteId,
    actorId: actorId,
  );
  @override
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) => _remote.acceptProjectInvitation(
    projectId: projectId,
    inviteId: inviteId,
    actorId: actorId,
  );

  @override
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
  }) => _remote.upsertRequiredRole(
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

  @override
  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  }) => _remote.deleteRequiredRole(
    projectId: projectId,
    actorId: actorId,
    roleId: roleId,
  );

  @override
  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) => _remote.addProjectTrack(
    projectId: projectId,
    actorId: actorId,
    trackId: trackId,
  );

  @override
  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) => _remote.removeProjectTrack(
    projectId: projectId,
    actorId: actorId,
    trackId: trackId,
  );
}
