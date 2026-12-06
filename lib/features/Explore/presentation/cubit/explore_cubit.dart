import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';
import 'package:t2mna/features/Explore/domain/usecases/get_explore_projects_usecase.dart';
import 'package:t2mna/features/Explore/domain/usecases/submit_application_usecase.dart';

import 'explore_state.dart';

@injectable
class ExploreCubit extends Cubit<ExploreState> {
  final GetExploreProjectsUseCase getExploreProjectsUseCase;
  final SubmitApplicationUseCase submitApplicationUseCase;

  ExploreCubit({
    required this.getExploreProjectsUseCase,
    required this.submitApplicationUseCase,
  }) : super(ExploreInitial());

  StreamSubscription<List<ExploreProjectEntity>>? projectsSub;
  List<ExploreProjectEntity> allProjects = const [];
  int selectedTabIndex = 0;
  String searchQuery = '';
  ExploreFilterState filters = const ExploreFilterState();

  void startWatchingProjects() {
    emit(ExploreLoading());
    projectsSub?.cancel();
    projectsSub = getExploreProjectsUseCase().listen(
      (projects) {
        allProjects = projects;
        emitFiltered();
      },
      onError: (e, stack) {
        debugPrint('Error watching explore projects: $e\n$stack');
        emit(ExploreError('Failed to load projects: $e'));
      },
    );
  }

  void updateSearch(String query) {
    searchQuery = query;
    emitFiltered();
  }

  void selectTab(int index) {
    selectedTabIndex = index;
    emitFiltered();
  }

  void applyFilters(ExploreFilterState newFilters) {
    filters = newFilters;
    emitFiltered();
  }

  void emitFiltered() {
    final q = searchQuery.trim().toLowerCase();

    final filtered = allProjects.where((p) {
      final matchesSearch =
          q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.stack.any((s) => s.toLowerCase().contains(q)) ||
          p.roles.any((r) => r.toLowerCase().contains(q));

      final matchesTab =
          selectedTabIndex == 0 ||
          (selectedTabIndex == 1
              ? (p.roles.any((r) => r.toLowerCase().contains('flutter')) ||
                    p.stack.any((s) => s.toLowerCase().contains('flutter')))
              : selectedTabIndex == 2
              ? p.category.toLowerCase().contains('depi')
              : p.isRemote);

      final matchesRoleFilter =
          filters.roles.isEmpty ||
          filters.roles.any(
            (role) =>
                p.roles.any(
                  (r) => r.toLowerCase().contains(role.toLowerCase()),
                ) ||
                p.stack.any(
                  (s) => s.toLowerCase().contains(role.toLowerCase()),
                ),
          );

      final matchesDomainFilter =
          filters.domains.isEmpty ||
          filters.domains.any(
            (d) => p.category.toLowerCase().contains(d.toLowerCase()),
          );

      final matchesCommitmentFilter =
          filters.commitment == 'Any' ||
          p.commitment.toLowerCase().contains(filters.commitment.toLowerCase());

      final matchesStageFilter =
          filters.stage == 'Any' ||
          p.stage.toLowerCase().contains(filters.stage.toLowerCase());

      return matchesSearch &&
          matchesTab &&
          matchesRoleFilter &&
          matchesDomainFilter &&
          matchesCommitmentFilter &&
          matchesStageFilter;
    }).toList();

    final current = state;
    if (current is ExploreLoaded) {
      emit(
        current.copyWith(
          allProjects: allProjects,
          visibleProjects: filtered,
          selectedTabIndex: selectedTabIndex,
          searchQuery: searchQuery,
          filters: filters,
          clearApplicationMessage: true,
          clearErrorMessage: true,
        ),
      );
    } else {
      emit(
        ExploreLoaded(
          allProjects: allProjects,
          visibleProjects: filtered,
          selectedTabIndex: selectedTabIndex,
          searchQuery: searchQuery,
          filters: filters,
        ),
      );
    }
  }

  Future<void> submitApplication({
    required ExploreProjectEntity project,
    required String roleTitle,
    required String pitch,
    required List<String> portfolioLinks,
    required String weeklyHours,
    required Set<String> availableDays,
  }) async {
    final current = state;
    if (current is! ExploreLoaded) return;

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
          roleTitle: roleTitle,
          applicantId: '',
          pitch: pitch,
          portfolioLinks: portfolioLinks,
          weeklyHours: weeklyHours,
          availableDays: availableDays.toList(),
        ),
      );

      emit(
        current.copyWith(
          isSubmittingApplication: false,
          applicationSuccessMessage:
              'Your application has been submitted successfully.',
        ),
      );
    } catch (e, stack) {
      debugPrint('Error submitting application: $e\n$stack');
      emit(
        current.copyWith(
          isSubmittingApplication: false,
          errorMessage: 'Failed to submit application: $e',
        ),
      );
    }
  }

  @override
  Future<void> close() {
    projectsSub?.cancel();
    return super.close();
  }
}
