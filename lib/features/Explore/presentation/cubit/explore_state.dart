import 'package:equatable/equatable.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';

enum ExploreSortOption { mostRelevant, latest, mostOpenSeats }

enum ExploreDetailStatus { initial, loading, loaded, notFound, error }

class ExploreFilterState extends Equatable {
  final Set<String> roles;
  final Set<String> domains;
  final Set<String> skills;
  final String commitment;
  final String stage;
  final String availability;

  const ExploreFilterState({
    this.roles = const {},
    this.domains = const {},
    this.skills = const {},
    this.commitment = 'Any',
    this.stage = 'Any',
    this.availability = 'All',
  });

  int get activeFilterCount {
    var count = 0;
    if (roles.isNotEmpty) count++;
    if (domains.isNotEmpty) count++;
    if (skills.isNotEmpty) count++;
    if (commitment != 'Any') count++;
    if (stage != 'Any') count++;
    if (availability != 'All') count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  ExploreFilterState copyWith({
    Set<String>? roles,
    Set<String>? domains,
    Set<String>? skills,
    String? commitment,
    String? stage,
    String? availability,
  }) {
    return ExploreFilterState(
      roles: roles ?? this.roles,
      domains: domains ?? this.domains,
      skills: skills ?? this.skills,
      commitment: commitment ?? this.commitment,
      stage: stage ?? this.stage,
      availability: availability ?? this.availability,
    );
  }

  @override
  List<Object?> get props => [
    roles,
    domains,
    skills,
    commitment,
    stage,
    availability,
  ];
}

abstract class ExploreState {}

class ExploreInitial extends ExploreState {}

class ExploreLoading extends ExploreState {}

class ExploreLoaded extends ExploreState {
  final List<ExploreProjectEntity> allProjects;
  final List<ExploreProjectEntity> visibleProjects;
  final List<ExploreProjectEntity> featuredProjects;
  final List<String> availableDomains;
  final String selectedDomain;
  final int selectedTabIndex;
  final String searchQuery;
  final ExploreFilterState filters;
  final ExploreSortOption sortOption;
  final bool isSubmittingApplication;
  final String? applicationSuccessMessage;
  final String? errorMessage;
  final bool isLoadingMore;
  final bool hasMoreProjects;
  final String? paginationError;

  // Project details state scoped strictly by [detailProjectId].
  final String? detailProjectId;
  final ExploreDetailStatus detailStatus;
  final ExploreProjectEntity? detailProject;
  final String? detailErrorMessage;
  final bool isResolvingWorkspace;

  ExploreLoaded({
    required this.allProjects,
    required this.visibleProjects,
    this.featuredProjects = const [],
    this.availableDomains = const ['All'],
    this.selectedDomain = 'All',
    this.selectedTabIndex = 0,
    this.searchQuery = '',
    this.filters = const ExploreFilterState(),
    this.sortOption = ExploreSortOption.mostRelevant,
    this.isSubmittingApplication = false,
    this.applicationSuccessMessage,
    this.errorMessage,
    this.isLoadingMore = false,
    this.hasMoreProjects = true,
    this.paginationError,
    this.detailProjectId,
    this.detailStatus = ExploreDetailStatus.initial,
    this.detailProject,
    this.detailErrorMessage,
    this.isResolvingWorkspace = false,
  });

  ExploreLoaded copyWith({
    List<ExploreProjectEntity>? allProjects,
    List<ExploreProjectEntity>? visibleProjects,
    List<ExploreProjectEntity>? featuredProjects,
    List<String>? availableDomains,
    String? selectedDomain,
    int? selectedTabIndex,
    String? searchQuery,
    ExploreFilterState? filters,
    ExploreSortOption? sortOption,
    bool? isSubmittingApplication,
    String? applicationSuccessMessage,
    String? errorMessage,
    bool clearApplicationMessage = false,
    bool clearErrorMessage = false,
    String? detailProjectId,
    ExploreDetailStatus? detailStatus,
    ExploreProjectEntity? detailProject,
    String? detailErrorMessage,
    bool clearDetailProject = false,
    bool clearDetailError = false,
    bool? isResolvingWorkspace,
  }) {
    return ExploreLoaded(
      allProjects: allProjects ?? this.allProjects,
      visibleProjects: visibleProjects ?? this.visibleProjects,
      featuredProjects: featuredProjects ?? this.featuredProjects,
      availableDomains: availableDomains ?? this.availableDomains,
      selectedDomain: selectedDomain ?? this.selectedDomain,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
      sortOption: sortOption ?? this.sortOption,
      isSubmittingApplication:
          isSubmittingApplication ?? this.isSubmittingApplication,
      applicationSuccessMessage: clearApplicationMessage
          ? null
          : (applicationSuccessMessage ?? this.applicationSuccessMessage),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      detailProjectId: detailProjectId ?? this.detailProjectId,
      detailStatus: detailStatus ?? this.detailStatus,
      detailProject: clearDetailProject
          ? null
          : (detailProject ?? this.detailProject),
      detailErrorMessage: clearDetailError
          ? null
          : (detailErrorMessage ?? this.detailErrorMessage),
      isResolvingWorkspace: isResolvingWorkspace ?? this.isResolvingWorkspace,
    );
  }
}

class ExploreError extends ExploreState {
  final String message;

  ExploreError(this.message);
}
