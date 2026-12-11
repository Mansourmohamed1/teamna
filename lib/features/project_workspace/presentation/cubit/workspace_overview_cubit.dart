import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member_profile.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_overview_summary.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/watch_workspace_overview_usecase.dart';

part 'workspace_overview_state.dart';

class WorkspaceOverviewCubit extends Cubit<WorkspaceOverviewState> {
  final WatchWorkspaceOverviewUseCase _useCase;

  WorkspaceOverviewCubit({required WatchWorkspaceOverviewUseCase useCase})
    : _useCase = useCase,
      super(const WorkspaceOverviewInitial());

  StreamSubscription<ProjectWorkspaceModel?>? _projectSubscription;
  StreamSubscription<List<WorkspaceTaskModel>>? _tasksSubscription;
  StreamSubscription<int>? _applicationsSubscription;

  ProjectWorkspaceModel? _latestProject;
  List<WorkspaceTaskModel> _latestTasks = const [];
  final Map<String, UserProfileModel> _cachedProfiles = {};
  final Set<String> _requestedProfileIds = {};
  int _pendingApplicationsCount = 0;

  String _currentUserId = '';
  bool _isLeader = false;
  bool _hasReceivedTasks = false;
  bool _hasReceivedProfiles = false;
  bool _projectMissing = false;
  String? _tasksErrorMessage;
  String? _projectErrorMessage;
  Completer<void>? _refreshCompleter;

  Future<void> start({
    required ProjectWorkspaceModel initialProject,
    required String currentUserId,
    required bool isLeader,
  }) async {
    _latestProject = initialProject;
    _latestTasks = const [];
    _cachedProfiles.clear();
    _requestedProfileIds.clear();
    _pendingApplicationsCount = 0;
    _currentUserId = currentUserId;
    _isLeader = isLeader;

    _subscribe(showLoading: true);
  }

  Future<void> refresh() async {
    if (_latestProject == null || isClosed) return;
    _cachedProfiles.clear();
    _requestedProfileIds.clear();

    final current = state;
    if (current is WorkspaceOverviewLoaded) {
      emit(current.copyWith(isRefreshing: true, clearTasksError: true));
    }

    _refreshCompleter?.complete();
    _refreshCompleter = Completer<void>();

    _subscribe(showLoading: current is! WorkspaceOverviewLoaded);

    await _refreshCompleter?.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () {
        if (!isClosed && state is WorkspaceOverviewLoaded) {
          final loaded = state as WorkspaceOverviewLoaded;
          if (loaded.isRefreshing) {
            emit(loaded.copyWith(isRefreshing: false));
          }
        }
      },
    );
  }

  void _subscribe({required bool showLoading}) {
    final previous = _detachSubscriptions();
    if (previous.isNotEmpty) {
      unawaited(Future.wait(previous.map((sub) => sub.cancel())));
    }
    if (isClosed || _latestProject == null) return;

    _hasReceivedTasks = false;
    _hasReceivedProfiles = false;
    _projectMissing = false;
    _tasksErrorMessage = null;
    _projectErrorMessage = null;
    _pendingApplicationsCount = 0;

    if (showLoading) {
      emit(const WorkspaceOverviewLoading());
    }

    final projectId = _latestProject!.id;
    if (projectId.trim().isEmpty) {
      emit(const WorkspaceOverviewMissing());
      _completeRefresh();
      return;
    }

    unawaited(_loadMissingMemberProfiles(_latestProject!));

    _projectSubscription = _useCase
        .watchProject(projectId)
        .listen(
          (project) {
            if (isClosed) return;
            if (project == null) {
              _projectMissing = true;
              emit(const WorkspaceOverviewMissing());
              _completeRefresh();
              return;
            }
            _projectMissing = false;
            _projectErrorMessage = null;
            _latestProject = project;
            unawaited(_loadMissingMemberProfiles(project));
            _emitComputedSummary();
          },
          onError: (Object error) {
            if (isClosed) return;
            _projectErrorMessage = _friendlyErrorMessage(error);
            if (state is! WorkspaceOverviewLoaded) {
              emit(WorkspaceOverviewError(message: _projectErrorMessage!));
            }
            _completeRefresh();
          },
        );

    _tasksSubscription = _useCase
        .watchProjectTasks(projectId)
        .listen(
          (tasks) {
            if (isClosed) return;
            _hasReceivedTasks = true;
            _tasksErrorMessage = null;
            _latestTasks = tasks;
            _emitComputedSummary();
            _completeRefresh();
          },
          onError: (Object error) {
            if (isClosed) return;
            _hasReceivedTasks = true;
            _tasksErrorMessage = _friendlyErrorMessage(error);
            _emitComputedSummary();
            _completeRefresh();
          },
        );

    // Only Leaders subscribe to pending project applications.
    if (_isLeader) {
      _applicationsSubscription = _useCase
          .watchPendingApplicationsCount(projectId)
          .listen(
            (pendingCount) {
              if (isClosed) return;
              _pendingApplicationsCount = pendingCount;
              _emitComputedSummary();
            },
            onError: (_) {
              // Keep overview resilient if application count fails.
            },
          );
    }
  }

  Future<void> _loadMissingMemberProfiles(ProjectWorkspaceModel project) async {
    final missingIds = project.members.keys
        .where(
          (id) =>
              id.trim().isNotEmpty &&
              !_cachedProfiles.containsKey(id) &&
              !_requestedProfileIds.contains(id),
        )
        .toList();

    if (missingIds.isEmpty) {
      if (!_hasReceivedProfiles) {
        _hasReceivedProfiles = true;
        _emitComputedSummary();
      }
      return;
    }

    _requestedProfileIds.addAll(missingIds);

    try {
      final fetched = await _useCase.getMemberProfiles(missingIds);
      if (isClosed) return;
      _cachedProfiles.addAll(fetched);
    } catch (_) {
      // Keep UI functional with member role/initials fallback if profile read fails.
    } finally {
      if (!isClosed) {
        _hasReceivedProfiles = true;
        _emitComputedSummary();
      }
    }
  }

  void _emitComputedSummary() {
    if (isClosed || _projectMissing || _latestProject == null) return;
    if (_projectErrorMessage != null && state is! WorkspaceOverviewLoaded) {
      emit(WorkspaceOverviewError(message: _projectErrorMessage!));
      return;
    }
    if ((!_hasReceivedTasks || !_hasReceivedProfiles) &&
        state is WorkspaceOverviewLoading) {
      return;
    }
    if (_projectErrorMessage != null && _tasksErrorMessage != null) {
      emit(WorkspaceOverviewError(message: _projectErrorMessage!));
      return;
    }

    final project = _latestProject!;
    final memberProfiles = project.members.values.map((member) {
      return WorkspaceMemberProfile.fromMemberAndUser(
        member: member,
        userProfile: _cachedProfiles[member.userId],
      );
    }).toList();

    final summary = WorkspaceOverviewSummary.compute(
      project: project,
      tasks: _latestTasks,
      members: memberProfiles,
      currentUserId: _currentUserId,
      isLeader: _isLeader,
      pendingApplicationsCount: _isLeader ? _pendingApplicationsCount : 0,
    );

    emit(
      WorkspaceOverviewLoaded(
        summary: summary,
        isRefreshing: false,
        tasksErrorMessage: _tasksErrorMessage,
      ),
    );
  }

  void _completeRefresh() {
    final completer = _refreshCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _refreshCompleter = null;
  }

  String _friendlyErrorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to view this data.';
        case 'unavailable':
          return 'Network unavailable. Check your connection and try again.';
        default:
          return 'Unable to sync workspace data right now.';
      }
    }
    return 'Something went wrong while loading workspace data.';
  }

  List<StreamSubscription<dynamic>> _detachSubscriptions() {
    final active = <StreamSubscription<dynamic>>[
      ?_projectSubscription,
      ?_tasksSubscription,
      ?_applicationsSubscription,
    ];
    _projectSubscription = null;
    _tasksSubscription = null;
    _applicationsSubscription = null;
    return active;
  }

  Future<void> _cancelSubscriptions() async {
    final active = _detachSubscriptions();
    if (active.isEmpty) return;
    await Future.wait(active.map((sub) => sub.cancel()));
  }

  @override
  Future<void> close() async {
    _completeRefresh();
    await _cancelSubscriptions();
    return super.close();
  }
}
