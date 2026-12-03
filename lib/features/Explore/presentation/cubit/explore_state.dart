import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';

class ExploreFilterState {
  final Set<String> roles;
  final Set<String> domains;
  final String commitment;
  final String stage;

  const ExploreFilterState({
    this.roles = const {},
    this.domains = const {},
    this.commitment = 'Any',
    this.stage = 'Any',
  });

  ExploreFilterState copyWith({
    Set<String>? roles,
    Set<String>? domains,
    String? commitment,
    String? stage,
  }) {
    return ExploreFilterState(
      roles: roles ?? this.roles,
      domains: domains ?? this.domains,
      commitment: commitment ?? this.commitment,
      stage: stage ?? this.stage,
    );
  }
}

abstract class ExploreState {}

class ExploreInitial extends ExploreState {}

class ExploreLoading extends ExploreState {}

class ExploreLoaded extends ExploreState {
  final List<ExploreProjectEntity> allProjects;
  final List<ExploreProjectEntity> visibleProjects;
  final int selectedTabIndex;
  final String searchQuery;
  final ExploreFilterState filters;
  final bool isSubmittingApplication;
  final String? applicationSuccessMessage;
  final String? errorMessage;

  ExploreLoaded({
    required this.allProjects,
    required this.visibleProjects,
    this.selectedTabIndex = 0,
    this.searchQuery = '',
    this.filters = const ExploreFilterState(),
    this.isSubmittingApplication = false,
    this.applicationSuccessMessage,
    this.errorMessage,
  });

  ExploreLoaded copyWith({
    List<ExploreProjectEntity>? allProjects,
    List<ExploreProjectEntity>? visibleProjects,
    int? selectedTabIndex,
    String? searchQuery,
    ExploreFilterState? filters,
    bool? isSubmittingApplication,
    String? applicationSuccessMessage,
    String? errorMessage,
    bool clearApplicationMessage = false,
    bool clearErrorMessage = false,
  }) {
    return ExploreLoaded(
      allProjects: allProjects ?? this.allProjects,
      visibleProjects: visibleProjects ?? this.visibleProjects,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
      isSubmittingApplication:
          isSubmittingApplication ?? this.isSubmittingApplication,
      applicationSuccessMessage: clearApplicationMessage
          ? null
          : (applicationSuccessMessage ?? this.applicationSuccessMessage),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }
}

class ExploreError extends ExploreState {
  final String message;

  ExploreError(this.message);
}
