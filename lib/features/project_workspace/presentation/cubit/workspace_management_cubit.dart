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
