enum RecruitmentEditIssue {
  terminalProject,
  invalidWindow,
  deadlineRequired,
  deadlinePassed,
  noSeats,
}

/// Validates settings before presenting a recruitment change for confirmation.
RecruitmentEditIssue? validateRecruitmentEdit({
  required String projectStatus,
  required String previousStatus,
  required String nextStatus,
  required DateTime now,
  required DateTime? opensAt,
  required DateTime? deadline,
  DateTime? previousDeadline,
  required int availableSeats,
}) {
  final opening = nextStatus == 'open' || nextStatus == 'reopened';
  final wasOpen =
      (previousStatus == 'open' || previousStatus == 'reopened') &&
      (previousDeadline == null || previousDeadline.isAfter(now));
  if (opening &&
      const {
        'completed',
        'cancelled',
        'canceled',
        'archived',
        'draft',
      }.contains(projectStatus.toLowerCase().trim())) {
    return RecruitmentEditIssue.terminalProject;
  }
  if (opening &&
      opensAt != null &&
      deadline != null &&
      !deadline.isAfter(opensAt)) {
    return RecruitmentEditIssue.invalidWindow;
  }
  if (opening && deadline == null && (!wasOpen || previousDeadline != null)) {
    return RecruitmentEditIssue.deadlineRequired;
  }
  if (opening && !wasOpen) {
    if (deadline == null) return RecruitmentEditIssue.deadlineRequired;
    if (!deadline.isAfter(now)) return RecruitmentEditIssue.deadlinePassed;
    if (availableSeats <= 0) return RecruitmentEditIssue.noSeats;
  }
  if (opening && deadline != null && !deadline.isAfter(now)) {
    return RecruitmentEditIssue.deadlinePassed;
  }
  return null;
}
