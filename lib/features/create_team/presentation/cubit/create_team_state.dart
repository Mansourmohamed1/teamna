import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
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
  final String projectName;
  final String problemStatement;
  final String selectedDomain;
  final Set<String> selectedStacks;
  final List<TeamRoleEntity> roles;
  final String selectedHours;
  final String selectedDuration;
  final String selectedTerm;
  final bool requireExitHandoff;
  final ProjectEntity? savedProject;
  final String? coverImageUrl;
  final String? localCoverImagePath;
  final bool removeCoverImage;

  CreateTeamLoaded({
    this.availableDomains = const [],
    this.techCategories = const {},
    this.projectName = '',
    this.problemStatement = '',
    this.selectedDomain = '',
    this.selectedStacks = const {},
    this.roles = const [],
    this.selectedHours = '5–10h',
    this.selectedDuration = '8 weeks',
    this.selectedTerm = 'Learning project',
    this.requireExitHandoff = true,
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

  int totalSeats() => roles.fold(0, (sum, r) => sum + r.count);

  String formattedStack() => selectedStacks.join(' · ');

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
    String? projectName,
    String? problemStatement,
    String? selectedDomain,
    Set<String>? selectedStacks,
    List<TeamRoleEntity>? roles,
    String? selectedHours,
    String? selectedDuration,
    String? selectedTerm,
    bool? requireExitHandoff,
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
      projectName: projectName ?? this.projectName,
      problemStatement: problemStatement ?? this.problemStatement,
      selectedDomain: selectedDomain ?? this.selectedDomain,
      selectedStacks: selectedStacks ?? this.selectedStacks,
      roles: roles ?? this.roles,
      selectedHours: selectedHours ?? this.selectedHours,
      selectedDuration: selectedDuration ?? this.selectedDuration,
      selectedTerm: selectedTerm ?? this.selectedTerm,
      requireExitHandoff: requireExitHandoff ?? this.requireExitHandoff,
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
