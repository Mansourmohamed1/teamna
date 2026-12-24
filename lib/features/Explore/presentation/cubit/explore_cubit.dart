import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/Explore/domain/usecases/get_explore_projects_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/resolve_explore_workspace_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/submit_application_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/watch_project_details_usecase.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

import 'explore_state.dart';

@injectable
class ExploreCubit extends Cubit<ExploreState> {
  final GetExploreProjectsUseCase getExploreProjectsUseCase;
  final SubmitApplicationUseCase submitApplicationUseCase;
  final WatchProjectDetailsUseCase watchProjectDetailsUseCase;
  final ResolveExploreWorkspaceUseCase resolveExploreWorkspaceUseCase;
  final String? currentUserIdOverride;

  ExploreCubit({
    required this.getExploreProjectsUseCase,
    required this.submitApplicationUseCase,
    required this.watchProjectDetailsUseCase,
    required this.resolveExploreWorkspaceUseCase,
    this.currentUserIdOverride,
  }) : super(ExploreInitial());

  static const List<String> _canonicalDomains = [
    'EdTech',
    'Health',
    'Transport',
    'E-commerce',
    'Social',
    'FinTech',
  ];

  StreamSubscription<List<ExploreProjectEntity>>? projectsSub;
  StreamSubscription<ExploreProjectEntity?>? _detailSub;

  List<ExploreProjectEntity> allProjects = const [];
  String selectedDomain = 'All';
  int selectedTabIndex = 0;
  String searchQuery = '';
  ExploreFilterState filters = const ExploreFilterState();
  ExploreSortOption sortOption = ExploreSortOption.mostRelevant;

  String get _currentUid {
    if (currentUserIdOverride != null) return currentUserIdOverride!;
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  bool _isLoadingMore = false;
  bool _hasMoreProjects = true;
  int _paginationGeneration = 0;

  void startWatchingProjects() {
    emit(ExploreLoading());
    projectsSub?.cancel();
    _paginationGeneration++;
    projectsSub = getExploreProjectsUseCase().listen(
      (projects) {
        allProjects = projects;
        _hasMoreProjects = projects.length >= 20;
        _isLoadingMore = false;
        emitFiltered();
      },
      onError: (e, stack) {
        debugPrint('Error watching explore projects: $e\n$stack');
        emit(ExploreError('Failed to load projects. Please try again.'));
      },
    );
  }

  Future<void> loadMoreProjects() async {
    if (_isLoadingMore || !_hasMoreProjects || allProjects.isEmpty) return;
    _isLoadingMore = true;
    final requestGeneration = _paginationGeneration;
    try {
      final lastId = allProjects.last.id;
      final nextBatch = await getExploreProjectsUseCase.repository
          .fetchMoreProjects(lastProjectId: lastId, limit: 20);
      if (requestGeneration != _paginationGeneration) {
        _isLoadingMore = false;
        return;
      }
      if (nextBatch.isEmpty) {
        _hasMoreProjects = false;
      } else {
        final existingIds = allProjects.map((p) => p.id).toSet();
        final uniqueNext = nextBatch
            .where((p) => !existingIds.contains(p.id))
            .toList();
        allProjects = [..._allProjectsWithDedup(allProjects, uniqueNext)];
        if (nextBatch.length < 20) {
          _hasMoreProjects = false;
        }
      }
      _isLoadingMore = false;
      emitFiltered();
    } catch (_) {
      if (requestGeneration == _paginationGeneration) {
        _isLoadingMore = false;
      }
    }
  }

  List<ExploreProjectEntity> _allProjectsWithDedup(
    List<ExploreProjectEntity> current,
    List<ExploreProjectEntity> next,
  ) => [...current, ...next];

  void updateSearch(String query) {
    searchQuery = query;
    emitFiltered();
  }

  void selectDomain(String domain) {
    selectedDomain = domain;
    final available = _buildAvailableDomains(allProjects);
    final idx = available.indexOf(domain);
    selectedTabIndex = idx >= 0 ? idx : 0;
    emitFiltered();
  }

  void selectTab(int index) {
    final available = _buildAvailableDomains(allProjects);
    if (index >= 0 && index < available.length) {
      selectedTabIndex = index;
      selectedDomain = available[index];
    } else {
      selectedTabIndex = 0;
      selectedDomain = 'All';
    }
    emitFiltered();
  }

  void applyFilters(ExploreFilterState newFilters) {
    filters = newFilters;
    emitFiltered();
  }

  void resetAllFilters() {
    selectedDomain = 'All';
    selectedTabIndex = 0;
    searchQuery = '';
    filters = const ExploreFilterState();
    emitFiltered();
  }

  void selectSortOption(ExploreSortOption option) {
    sortOption = option;
    emitFiltered();
  }

  List<String> _buildAvailableDomains(List<ExploreProjectEntity> projects) {
    final seen = <String>{};
    final result = <String>['All'];

    void addDomain(String raw) {
      final clean = ProjectImageResolver.displayDomainLabel(raw);
      if (clean.isEmpty || clean == 'General') return;
      final key = clean.toLowerCase();
      if (seen.add(key)) {
        result.add(clean);
      }
    }

    for (final d in _canonicalDomains) {
      addDomain(d);
    }
    for (final p in projects) {
      addDomain(p.category);
    }
    return result;
  }

  List<ExploreProjectEntity> _computeFeaturedProjects(
    List<ExploreProjectEntity> projects,
  ) {
    final uid = _currentUid;
    final eligible = projects
        .where((p) => p.isEligibleForFeatured(uid))
        .toList();

    eligible.sort((a, b) {
      if (a.matchScore != b.matchScore) {
        return b.matchScore.compareTo(a.matchScore);
      }
      if (a.resolvedOpenSeats != b.resolvedOpenSeats) {
        return b.resolvedOpenSeats.compareTo(a.resolvedOpenSeats);
      }
      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    return eligible.take(5).toList();
  }

  static bool _matchesCommitment(
    ExploreProjectEntity project,
    String commitmentFilter,
  ) {
    if (commitmentFilter == 'Any') return true;
    final hours = project.weeklyHours;
    if (hours != null) {
      if (commitmentFilter == 'Under 5h') return hours < 5;
      if (commitmentFilter == '5–10h') return hours >= 5 && hours <= 10;
      if (commitmentFilter == '10h+') return hours > 10;
    }
    final normalized = project.commitment.toLowerCase();
    return normalized.contains(commitmentFilter.toLowerCase());
  }

  void emitFiltered() {
    final q = searchQuery.trim().toLowerCase();
    final availableDomains = _buildAvailableDomains(allProjects);
    final activeDomain = availableDomains.contains(selectedDomain)
        ? selectedDomain
        : 'All';

    final filtered = allProjects.where((p) {
      final matchesSearch =
          q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.leader.toLowerCase().contains(q) ||
          p.stack.any((s) => s.toLowerCase().contains(q)) ||
          p.roles.any((r) => r.toLowerCase().contains(q));

      final matchesDomainPill =
          activeDomain == 'All' ||
          ProjectImageResolver.normalizeDomainKey(p.category) ==
              ProjectImageResolver.normalizeDomainKey(activeDomain);

      final matchesRoleFilter =
          filters.roles.isEmpty ||
          filters.roles.any(
            (role) =>
                p.roles.any(
                  (r) => r.toLowerCase().contains(role.toLowerCase()),
                ) ||
                p.openRoles.any(
                  (r) =>
                      !r.filled &&
                      r.title.toLowerCase().contains(role.toLowerCase()),
                ),
          );

      final matchesDomainFilter =
          filters.domains.isEmpty ||
          filters.domains.any(
            (d) =>
                ProjectImageResolver.normalizeDomainKey(p.category) ==
                    ProjectImageResolver.normalizeDomainKey(d) ||
                p.category.toLowerCase().contains(d.toLowerCase()),
          );

      final matchesSkillsFilter =
          filters.skills.isEmpty ||
          filters.skills.any(
            (skill) => p.stack.any(
              (s) => s.toLowerCase().contains(skill.toLowerCase()),
            ),
          );

      final matchesCommitmentFilter = _matchesCommitment(p, filters.commitment);

      final matchesStageFilter =
          filters.stage == 'Any' ||
          p.stage.toLowerCase().contains(filters.stage.toLowerCase());

      final matchesAvailabilityFilter =
          filters.availability == 'All' ||
          (filters.availability == 'Open for applications' &&
              p.isOpenForApplications) ||
          (filters.availability == 'Has open seats' && p.resolvedOpenSeats > 0);

      return matchesSearch &&
          matchesDomainPill &&
          matchesRoleFilter &&
          matchesDomainFilter &&
          matchesSkillsFilter &&
          matchesCommitmentFilter &&
          matchesStageFilter &&
          matchesAvailabilityFilter;
    }).toList();

    filtered.sort((a, b) {
      switch (sortOption) {
        case ExploreSortOption.latest:
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final timeCmp = bTime.compareTo(aTime);
          if (timeCmp != 0) return timeCmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case ExploreSortOption.mostOpenSeats:
          final seatsCmp = b.resolvedOpenSeats.compareTo(a.resolvedOpenSeats);
          if (seatsCmp != 0) return seatsCmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case ExploreSortOption.mostRelevant:
          if (a.matchScore != b.matchScore) {
            return b.matchScore.compareTo(a.matchScore);
          }
          if (a.isOpenForApplications != b.isOpenForApplications) {
            return a.isOpenForApplications ? -1 : 1;
          }
          if (a.resolvedOpenSeats != b.resolvedOpenSeats) {
            return b.resolvedOpenSeats.compareTo(a.resolvedOpenSeats);
          }
          final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
      }
    });

    final featured = _computeFeaturedProjects(allProjects);
    final current = state;
    if (current is ExploreLoaded) {
      emit(
        current.copyWith(
          allProjects: allProjects,
          visibleProjects: filtered,
          featuredProjects: featured,
          availableDomains: availableDomains,
          selectedDomain: activeDomain,
          selectedTabIndex: selectedTabIndex,
          searchQuery: searchQuery,
          filters: filters,
          sortOption: sortOption,
          clearApplicationMessage: true,
          clearErrorMessage: true,
        ),
      );
    } else {
      emit(
        ExploreLoaded(
          allProjects: allProjects,
          visibleProjects: filtered,
          featuredProjects: featured,
          availableDomains: availableDomains,
          selectedDomain: activeDomain,
          selectedTabIndex: selectedTabIndex,
          searchQuery: searchQuery,
          filters: filters,
          sortOption: sortOption,
        ),
      );
    }
  }

  /// Subscribes to live authoritative details for [projectId].
  /// Always clears any previously displayed project before subscribing so
  /// stale project details never appear while switching projects.
  void loadProjectDetails(String projectId) {
    final cleanId = projectId.trim();
    _detailSub?.cancel();

    final baseLoaded = state is ExploreLoaded
        ? (state as ExploreLoaded)
        : ExploreLoaded(
            allProjects: allProjects,
            visibleProjects: const [],
            featuredProjects: const [],
            availableDomains: _buildAvailableDomains(allProjects),
            selectedDomain: selectedDomain,
            selectedTabIndex: selectedTabIndex,
            searchQuery: searchQuery,
            filters: filters,
            sortOption: sortOption,
          );

    if (cleanId.isEmpty) {
      emit(
        baseLoaded.copyWith(
          detailProjectId: cleanId,
          detailStatus: ExploreDetailStatus.notFound,
          clearDetailProject: true,
          clearDetailError: true,
        ),
      );
      return;
    }

    emit(
      baseLoaded.copyWith(
        detailProjectId: cleanId,
        detailStatus: ExploreDetailStatus.loading,
        clearDetailProject: true,
        clearDetailError: true,
        clearApplicationMessage: true,
        clearErrorMessage: true,
      ),
    );

    _detailSub = watchProjectDetailsUseCase(cleanId).listen(
      (project) {
        if (isClosed) return;
        final latest = state is ExploreLoaded
            ? (state as ExploreLoaded)
            : baseLoaded;
        if (latest.detailProjectId != cleanId) return;

        if (project == null || project.id != cleanId) {
          emit(
            latest.copyWith(
              detailProjectId: cleanId,
              detailStatus: ExploreDetailStatus.notFound,
              clearDetailProject: true,
              clearDetailError: true,
            ),
          );
          return;
        }

        emit(
          latest.copyWith(
            detailProjectId: cleanId,
            detailStatus: ExploreDetailStatus.loaded,
            detailProject: project,
            clearDetailError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stack) {
        if (isClosed) return;
        debugPrint('Error watching project details ($cleanId): $error\n$stack');
        final latest = state is ExploreLoaded
            ? (state as ExploreLoaded)
            : baseLoaded;
        if (latest.detailProjectId != cleanId) return;
        emit(
          latest.copyWith(
            detailProjectId: cleanId,
            detailStatus: ExploreDetailStatus.error,
            clearDetailProject: true,
            detailErrorMessage: error.toString().replaceFirst(
              'Exception: ',
              '',
            ),
          ),
        );
      },
    );
  }

  Future<ApplicationWorkspaceResolution> resolveProjectWorkspace(
    String projectId,
  ) async {
    final current = state;
    if (current is ExploreLoaded && !isClosed) {
      emit(current.copyWith(isResolvingWorkspace: true));
    }
    try {
      return await resolveExploreWorkspaceUseCase(projectId);
    } finally {
      final latest = state;
      if (latest is ExploreLoaded && !isClosed) {
        emit(latest.copyWith(isResolvingWorkspace: false));
      }
    }
  }

  Future<void> submitApplication({
    required ExploreProjectEntity project,
    String? roleId,
    required String roleTitle,
    required String pitch,
    required List<String> portfolioLinks,
    required String weeklyHours,
    required Set<String> availableDays,
  }) async {
    final current = state;
    if (current is! ExploreLoaded || current.isSubmittingApplication) return;

    emit(
      current.copyWith(
        isSubmittingApplication: true,
        clearApplicationMessage: true,
        clearErrorMessage: true,
      ),
    );

    try {
      await submitApplicationUseCase(
        ApplicationEntity(
          projectId: project.id,
          projectName: project.title,
          roleId: roleId,
          roleTitle: roleTitle,
          applicantId: '',
          pitch: pitch,
          portfolioLinks: portfolioLinks,
          weeklyHours: weeklyHours,
          availableDays: availableDays.toList(),
        ),
      );

      final latest = state;
      if (latest is ExploreLoaded && !isClosed) {
        emit(
          latest.copyWith(
            isSubmittingApplication: false,
            applicationSuccessMessage:
                'Your application has been submitted successfully.',
          ),
        );
      }
    } catch (e, stack) {
      debugPrint('Error submitting application: $e\n$stack');
      final latest = state;
      if (latest is ExploreLoaded && !isClosed) {
        emit(
          latest.copyWith(
            isSubmittingApplication: false,
            errorMessage: e.toString().replaceFirst('Exception: ', ''),
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    projectsSub?.cancel();
    _detailSub?.cancel();
    return super.close();
  }
}
