import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

abstract class CreateTeamState {}

class CreateTeamInitial extends CreateTeamState {}

class CreateTeamLoading extends CreateTeamState {
  final double? uploadProgress;

  CreateTeamLoading({this.uploadProgress});
}

class CreateTeamLoaded extends CreateTeamState {
  final List<String> availableDomains;
  final Map<String, List<String>> techCategories;
  final TechCatalogData techCatalog;
  final String selectedMainTrackId;
  final String selectedMainTrackName;
  final Set<String> selectedTrackIds;
  final Set<String> selectedSpecializationIds;
  final Set<String> expandedTrackIds;
  final Set<String> dismissedGeneratedRoleKeys;
  final List<TeamRoleEntity> availableSuggestions;
  final List<CustomTrackEntry> customTracks;
  final String projectName;
  final String problemStatement;
  final String selectedDomain;
  final Set<String> selectedStacks;
  final List<TeamRoleEntity> roles;
  final String selectedHours;
  final String selectedDuration;
  final String selectedTerm;
  final bool requireExitHandoff;
  final DateTime? recruitmentOpensAt;
  final DateTime? recruitmentDeadline;
  final ProjectEntity? savedProject;
  final String? coverImageUrl;
  final String? localCoverImagePath;
  final bool removeCoverImage;

  CreateTeamLoaded({
    this.availableDomains = const [],
    this.techCategories = const {},
    this.techCatalog = const TechCatalogData(),
    this.selectedMainTrackId = '',
    this.selectedMainTrackName = '',
    this.selectedTrackIds = const {},
    this.selectedSpecializationIds = const {},
    this.expandedTrackIds = const {},
    this.dismissedGeneratedRoleKeys = const {},
    this.availableSuggestions = const [],
    this.customTracks = const [],
    this.projectName = '',
    this.problemStatement = '',
    this.selectedDomain = '',
    this.selectedStacks = const {},
    this.roles = const [],
    this.selectedHours = '5–10h',
    this.selectedDuration = '8 weeks',
    this.selectedTerm = 'Learning project',
    this.requireExitHandoff = true,
    this.recruitmentOpensAt,
    this.recruitmentDeadline,
    this.savedProject,
    this.coverImageUrl,
    this.localCoverImagePath,
    this.removeCoverImage = false,
  });

  bool get hasLocalCoverImage =>
      localCoverImagePath != null && localCoverImagePath!.trim().isNotEmpty;

  bool get hasRemoteCoverImage =>
      !removeCoverImage &&
      coverImageUrl != null &&
      coverImageUrl!.trim().isNotEmpty;

  bool get hasCustomCoverImage => hasLocalCoverImage || hasRemoteCoverImage;

  String? get effectiveCoverImageUrl =>
      removeCoverImage ? null : coverImageUrl?.trim();

  TechCatalogData get effectiveCatalog {
    if (customTracks.isEmpty) return techCatalog;
    final customItems = customTracks
        .map((c) => c.toTrackCatalogItem())
        .toList();
    return TechCatalogData(
      tracks: [...techCatalog.tracks, ...customItems],
      technologies: techCatalog.technologies,
      skills: techCatalog.skills,
    );
  }

  int totalSeats() => roles.fold(0, (sum, r) => sum + r.count);

  int totalMustHaveSkills() => roles.fold(0, (sum, r) => sum + r.mustHaveCount);

  int totalNiceToHaveSkills() =>
      roles.fold(0, (sum, r) => sum + r.niceToHaveCount);

  String formattedStack() => selectedStacks.join(' · ');

  List<ProjectTechnologyEntry> structuredTechnologies() {
    final catalogByName = {
      for (final t in techCatalog.technologies) t.normalizedName: t,
    };
    return selectedStacks.map((name) {
      final clean = name.trim();
      final match = catalogByName[clean.toLowerCase()];
      return ProjectTechnologyEntry(
        id: match?.id,
        name: match?.name ?? clean,
        isCustom: match == null,
      );
    }).toList();
  }

  String formattedOpenSeats() {
    final activeRoles = roles
        .where((r) => r.count > 0 || r.category == 'custom')
        .toList();
    if (activeRoles.isEmpty) return 'No seats selected';
    return activeRoles.map((r) => '${r.title}: ${r.count}').join(' · ');
  }

  String formattedCommitment() => '$selectedHours · $selectedDuration';

  CreateTeamLoaded copyWith({
    List<String>? availableDomains,
    Map<String, List<String>>? techCategories,
    TechCatalogData? techCatalog,
    String? selectedMainTrackId,
    String? selectedMainTrackName,
    Set<String>? selectedTrackIds,
    Set<String>? selectedSpecializationIds,
    Set<String>? expandedTrackIds,
    Set<String>? dismissedGeneratedRoleKeys,
    List<TeamRoleEntity>? availableSuggestions,
    List<CustomTrackEntry>? customTracks,
    String? projectName,
    String? problemStatement,
    String? selectedDomain,
    Set<String>? selectedStacks,
    List<TeamRoleEntity>? roles,
    String? selectedHours,
    String? selectedDuration,
    String? selectedTerm,
    bool? requireExitHandoff,
    DateTime? recruitmentOpensAt,
    DateTime? recruitmentDeadline,
    ProjectEntity? savedProject,
    String? coverImageUrl,
    String? localCoverImagePath,
    bool? removeCoverImage,
    bool clearCoverImageUrl = false,
    bool clearLocalCoverImagePath = false,
  }) {
    return CreateTeamLoaded(
      availableDomains: availableDomains ?? this.availableDomains,
      techCategories: techCategories ?? this.techCategories,
      techCatalog: techCatalog ?? this.techCatalog,
      selectedMainTrackId: selectedMainTrackId ?? this.selectedMainTrackId,
      selectedMainTrackName:
          selectedMainTrackName ?? this.selectedMainTrackName,
      selectedTrackIds: selectedTrackIds ?? this.selectedTrackIds,
      selectedSpecializationIds:
          selectedSpecializationIds ?? this.selectedSpecializationIds,
      expandedTrackIds: expandedTrackIds ?? this.expandedTrackIds,
      dismissedGeneratedRoleKeys:
          dismissedGeneratedRoleKeys ?? this.dismissedGeneratedRoleKeys,
      availableSuggestions: availableSuggestions ?? this.availableSuggestions,
      customTracks: customTracks ?? this.customTracks,
      projectName: projectName ?? this.projectName,
      problemStatement: problemStatement ?? this.problemStatement,
      selectedDomain: selectedDomain ?? this.selectedDomain,
      selectedStacks: selectedStacks ?? this.selectedStacks,
      roles: roles ?? this.roles,
      selectedHours: selectedHours ?? this.selectedHours,
      selectedDuration: selectedDuration ?? this.selectedDuration,
      selectedTerm: selectedTerm ?? this.selectedTerm,
      requireExitHandoff: requireExitHandoff ?? this.requireExitHandoff,
      recruitmentOpensAt: recruitmentOpensAt ?? this.recruitmentOpensAt,
      recruitmentDeadline: recruitmentDeadline ?? this.recruitmentDeadline,
      savedProject: savedProject ?? this.savedProject,
      coverImageUrl: clearCoverImageUrl
          ? null
          : (coverImageUrl ?? this.coverImageUrl),
      localCoverImagePath: clearLocalCoverImagePath
          ? null
          : (localCoverImagePath ?? this.localCoverImagePath),
      removeCoverImage: removeCoverImage ?? this.removeCoverImage,
    );
  }
}

class CreateTeamSuccess extends CreateTeamState {
  final ProjectEntity project;
  final bool isDraft;

  CreateTeamSuccess({required this.project, this.isDraft = false});
}

class CreateTeamError extends CreateTeamState {
  final String message;

  CreateTeamError(this.message);
}
