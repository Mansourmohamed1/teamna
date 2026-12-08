import 'home_project_entity.dart';

class HomeSummaryEntity {
  final String userName;
  final String userInitials;
  final String? userPhotoUrl;
  final int activeProjectsCount;
  final int pendingInvitesCount;
  final int openTasksCount;
  final int draftProjectsCount;
  final int matchingProjectsCount;
  final List<String> userStack;
  final List<HomeProjectEntity> recommendedProjects;
  final List<HomeProjectEntity> draftProjects;

  const HomeSummaryEntity({
    required this.userName,
    required this.userInitials,
    this.userPhotoUrl,
    required this.activeProjectsCount,
    required this.pendingInvitesCount,
    required this.openTasksCount,
    required this.draftProjectsCount,
    required this.matchingProjectsCount,
    required this.userStack,
    required this.recommendedProjects,
    required this.draftProjects,
  });
}