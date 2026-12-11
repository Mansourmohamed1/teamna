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
}
