import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/workspace_management_usecases.dart';
part 'workspace_management_state.dart';

class WorkspaceManagementCubit extends Cubit<WorkspaceManagementState> {
  WorkspaceManagementCubit(this._useCases)
    : super(const WorkspaceManagementState());
  final WorkspaceManagementUseCases _useCases;
  StreamSubscription<List<ProjectMemberProfile>>? _members;
  StreamSubscription<List<ProjectApplicationModel>>? _applications;
  StreamSubscription<List<WorkspaceHandoff>>? _handoffs;

  Future<void> watchWorkspace(
    String projectId, {
    bool watchApplications = false,
  }) async {
    emit(state.copyWith(loading: true, clearError: true));
    await _members?.cancel();
    await _applications?.cancel();
    await _handoffs?.cancel();
    _members = _useCases
        .watchMembers(projectId)
        .listen(
          (items) => emit(state.copyWith(loading: false, members: items)),
          onError: _onError,
        );
    if (watchApplications) {
      _applications = _useCases
          .watchApplications(projectId)
          .listen(
            (items) =>
                emit(state.copyWith(loading: false, applications: items)),
            onError: _onError,
          );
    } else {
      emit(state.copyWith(applications: const []));
    }
    _handoffs = _useCases
        .watchHandoffs(projectId)
        .listen(
          (items) => emit(state.copyWith(loading: false, handoffs: items)),
          onError: _onError,
        );
  }

  void _onError(Object error, [StackTrace? stackTrace]) {
    if (!isClosed) {
      emit(state.copyWith(loading: false, error: error.toString()));
    }
  }

  Future<void> updateProject(
    String id,
    Map<String, dynamic> changes, {
    String? actorId,
  }) => _run(
    () => _useCases.updateProject(id, changes, actorId: actorId),
    'Project information saved.',
  );
  Future<void> updateMemberLeadership({
    required String projectId,
    required String actorId,
    required String memberId,
    required WorkspaceLeadershipRole leadershipRole,
    required Map<String, bool> permissions,
  }) => _run(
    () => _useCases.updateMemberLeadership(
      projectId: projectId,
      actorId: actorId,
      memberId: memberId,
      leadershipRole: leadershipRole,
      permissions: permissions,
    ),
    'Member access updated.',
  );
  Future<void> removeMember({
    required String projectId,
    required String actorId,
    required String memberId,
  }) => _run(
    () => _useCases.removeMember(
      projectId: projectId,
      actorId: actorId,
      memberId: memberId,
    ),
    'Member removed from project.',
  );
  Future<bool> transferProjectOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
  }) async {
    if (state.submitting) return false;
    emit(
      state.copyWith(submitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _useCases.transferProjectOwnership(
        projectId: projectId,
        targetUid: targetUid,
        idempotencyKey: idempotencyKey,
      );
      if (!isClosed) {
        emit(
          state.copyWith(
            submitting: false,
            successMessage: 'Project ownership transferred.',
          ),
        );
      }
      return true;
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(submitting: false, error: error.toString()));
      }
      return false;
    }
  }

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
  }) => _run(
    () => _useCases.upsertRequiredRole(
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
    ),
    roleId == null ? 'Role added.' : 'Role updated.',
  );

  Future<void> deleteRequiredRole({
    required String projectId,
    required String actorId,
    required String roleId,
  }) => _run(
    () => _useCases.deleteRequiredRole(
      projectId: projectId,
      actorId: actorId,
      roleId: roleId,
    ),
    'Role removed.',
  );

  Future<void> addProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) => _run(
    () => _useCases.addProjectTrack(
      projectId: projectId,
      actorId: actorId,
      trackId: trackId,
    ),
    'Track added.',
  );

  Future<void> removeProjectTrack({
    required String projectId,
    required String actorId,
    required String trackId,
  }) => _run(
    () => _useCases.removeProjectTrack(
      projectId: projectId,
      actorId: actorId,
      trackId: trackId,
    ),
    'Track removed.',
  );
  Future<void> createHandoff(WorkspaceHandoff handoff) => _run(() async {
    await _useCases.createHandoff(handoff);
  }, 'Handoff submitted.');
  Future<void> respondToHandoff({
    required String projectId,
    required String handoffId,
    required String actorId,
    required WorkspaceHandoffStatus status,
    String? reason,
  }) => _run(
    () => _useCases.respondToHandoff(
      projectId: projectId,
      handoffId: handoffId,
      actorId: actorId,
      status: status,
      reason: reason,
    ),
    'Handoff updated.',
  );
  Future<void> completeLeave({
    required String projectId,
    required String handoffId,
    required String actorId,
  }) => _run(
    () => _useCases.completeLeave(
      projectId: projectId,
      handoffId: handoffId,
      actorId: actorId,
    ),
    'Member exit completed.',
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
  }) => _useCases.createProjectInvitation(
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
  }) => _run(
    () => _useCases.revokeProjectInvitation(
      projectId: projectId,
      inviteId: inviteId,
      actorId: actorId,
    ),
    'Invitation revoked.',
  );

  Future<void> acceptProjectInvitation({
    required String projectId,
    required String inviteId,
    required String actorId,
  }) => _run(
    () => _useCases.acceptProjectInvitation(
      projectId: projectId,
      inviteId: inviteId,
      actorId: actorId,
    ),
    'Invitation accepted! Welcome to the team.',
  );

  Future<void> _run(Future<void> Function() action, String success) async {
    if (state.submitting) return;
    emit(
      state.copyWith(submitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await action();
      if (!isClosed) {
        emit(state.copyWith(submitting: false, successMessage: success));
      }
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(submitting: false, error: e.toString()));
      }
    }
  }

  void clearFeedback() =>
      emit(state.copyWith(clearError: true, clearSuccess: true));
  @override
  Future<void> close() async {
    await _members?.cancel();
    await _applications?.cancel();
    await _handoffs?.cancel();
    return super.close();
  }
}
