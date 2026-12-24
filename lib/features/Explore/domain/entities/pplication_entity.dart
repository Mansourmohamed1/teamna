class ApplicationEntity {
  final String? id;
  final String projectId;
  final String projectName;
  final String? roleId;
  final String roleTitle;
  final String applicantId;
  final String pitch;
  final List<String> portfolioLinks;
  final String weeklyHours;
  final List<String> availableDays;
  final String status;

  const ApplicationEntity({
    this.id,
    required this.projectId,
    required this.projectName,
    this.roleId,
    required this.roleTitle,
    required this.applicantId,
    required this.pitch,
    required this.portfolioLinks,
    required this.weeklyHours,
    required this.availableDays,
    this.status = 'pending',
  });
}
