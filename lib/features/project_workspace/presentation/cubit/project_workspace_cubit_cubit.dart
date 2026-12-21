import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_workspace_remote_datasources.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';

part 'project_workspace_cubit_state.dart';

class ProjectWorkspaceCubitCubit extends Cubit<ProjectWorkspaceCubitState> {
  ProjectWorkspaceCubitCubit(this._projectWorkspaceUsecase)
    : super(ProjectWorkspaceCubitInitial());

  final ProjectWorkspaceUsecase _projectWorkspaceUsecase;

  StreamSubscription<List<ProjectWorkspaceModel>>? _projectsSubscription;
  List<ProjectWorkspaceModel> _latestProjects = const [];
  final Map<String, UserProfileModel> _cachedProfiles = {};
  final Set<String> _requestedProfileIds = {};
  Map<String, WorkspaceProjectTaskStats> _taskStats = {};
  int _watchGeneration = 0;

  void watchMyProjects(String userId) {
    final generation = ++_watchGeneration;
    final previous = _projectsSubscription;
    _projectsSubscription = null;
    if (previous != null) unawaited(previous.cancel());
    emit(ProjectWorkspaceCubitLoading());
    _latestProjects = const [];
    _cachedProfiles.clear();
    _requestedProfileIds.clear();
    _taskStats = {};

    _projectsSubscription = _projectWorkspaceUsecase
        .call(userId)
        .listen(
          (projects) async {
            if (isClosed || generation != _watchGeneration) return;
            _latestProjects = projects;
            final isInitialLoading =
                state is ProjectWorkspaceCubitLoading ||
                state is ProjectWorkspaceCubitInitial;
            if (isInitialLoading && projects.isNotEmpty) {
              await _enrichProjects(projects, generation: generation);
              if (!isClosed && generation == _watchGeneration) _emitSuccess();
            } else {
              _emitSuccess();
              unawaited(
                _enrichProjects(projects, generation: generation),
              );
            }
          },
          onError: (error, stackTrace) {
            if (isClosed || generation != _watchGeneration) return;
            emit(ProjectWorkspaceCubitError(error.toString()));
          },
        );
  }

  Future<void> refreshEnrichments() async {
    if (_latestProjects.isEmpty || isClosed) return;
    _requestedProfileIds.clear();
    await _enrichProjects(
      _latestProjects,
      forceTaskStats: true,
      generation: _watchGeneration,
    );
  }

  void _emitSuccess() {
    if (isClosed) return;
    emit(
      ProjectWorkspaceCubitSuccess(
        _latestProjects,
        memberProfiles: Map<String, UserProfileModel>.unmodifiable(
          _cachedProfiles,
        ),
        taskStats: Map<String, WorkspaceProjectTaskStats>.unmodifiable(
          _taskStats,
        ),
      ),
    );
  }

  Future<void> _enrichProjects(
    List<ProjectWorkspaceModel> projects, {
    bool forceTaskStats = false,
    required int generation,
  }) async {
    if (projects.isEmpty || isClosed || generation != _watchGeneration) return;

    final missingProfileIds = <String>{};
    final projectIds = <String>[];

    for (final project in projects) {
      if (project.id.trim().isNotEmpty) {
        projectIds.add(project.id);
      }
      for (final memberId in project.members.keys) {
        final clean = memberId.trim();
        if (clean.isNotEmpty &&
            !_cachedProfiles.containsKey(clean) &&
            !_requestedProfileIds.contains(clean)) {
          missingProfileIds.add(clean);
        }
      }
    }

    var changed = false;

    if (missingProfileIds.isNotEmpty) {
      _requestedProfileIds.addAll(missingProfileIds);
      try {
        final fetched = await _projectWorkspaceUsecase.getMemberProfiles(
          missingProfileIds.toList(),
        );
        if (!isClosed && generation == _watchGeneration && fetched.isNotEmpty) {
          _cachedProfiles.addAll(fetched);
          changed = true;
        }
      } catch (_) {
        // Keep initials fallback when profiles cannot be fetched.
      }
    }

    if (isClosed || generation != _watchGeneration) return;

    if (forceTaskStats || projectIds.any((id) => !_taskStats.containsKey(id))) {
      try {
        final stats = await _projectWorkspaceUsecase.getProjectsTaskStats(
          projectIds,
        );
        if (!isClosed && generation == _watchGeneration && stats.isNotEmpty) {
          _taskStats = {..._taskStats, ...stats};
          changed = true;
        }
      } catch (_) {
        // Keep seat-capacity / no-tasks fallback when task stats fail.
      }
    }

    if (changed && !isClosed && generation == _watchGeneration) {
      _emitSuccess();
    }
  }

  @override
  Future<void> close() async {
    ++_watchGeneration;
    await _projectsSubscription?.cancel();
    return super.close();
  }
}
