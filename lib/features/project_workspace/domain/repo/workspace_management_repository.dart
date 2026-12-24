import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';

abstract class WorkspaceManagementRepository {
  Stream<List<ProjectMemberProfile>> watchMembers(String projectId);
  Stream<List<ProjectApplicationModel>> watchApplications(String projectId);
  Stream<List<WorkspaceHandoff>> watchHandoffs(String projectId);
  Future<void> updateProject(
    String projectId,
    Map<String, dynamic> changes, {
    String? actorId,
  });
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  });
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  });
  Future<void> transferProjectOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
  });
  Future<String> createHandoff(WorkspaceHandoff handoff);
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  });
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  });
  Future<String> createProjectInvitation({
    required String projectId,
    required String actorId,
    String roleTitle = 'Member',
    String? roleId,
    String invitationType = 'general',
    int maxUses = 1,
    int expiresInDays = 7,
    required String idempotencyKey,
  });

  Future<void> revokeProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  });
  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  });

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
  });

  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  });

  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  });

  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  });
}
