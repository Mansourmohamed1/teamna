/// Returns whether an application refers to a specific persisted project role.
///
/// New applications carry a stable role ID, which takes precedence over a
/// display title. Older applications may only contain the title, so those use
/// a normalized title fallback for backward compatibility.
bool applicationMatchesRole(
  Map<String, dynamic> application, {
  required String roleId,
  required String roleTitle,
}) {
  final applicationRoleId = (application['roleId'] ?? '').toString().trim();
  if (applicationRoleId.isNotEmpty) return applicationRoleId == roleId;

  final expectedTitle = roleTitle.trim().toLowerCase();
  return expectedTitle.isNotEmpty &&
      (application['roleTitle'] ?? '').toString().trim().toLowerCase() ==
          expectedTitle;
}

bool isPendingApplication(Map<String, dynamic> application) =>
    (application['status'] ?? 'pending').toString().trim().toLowerCase() ==
    'pending';

/// Capacity must leave room for members already assigned to a role and
/// applications the owner still needs to review. The server rechecks this in
/// its transaction; this helper keeps the editor's guidance aligned with it.
int minimumRoleCapacity({
  required int storedFilledSeats,
  required int assignedMembers,
  required int pendingApplications,
}) {
  final occupied = storedFilledSeats > assignedMembers
      ? storedFilledSeats
      : assignedMembers;
  return occupied + (pendingApplications > 0 ? pendingApplications : 0);
}

/// Stable member role IDs take precedence over display titles. Legacy member
/// records without a role ID continue to match by normalized role title.
bool membershipMatchesRole(
  Map<String, dynamic> membership, {
  required String roleId,
  required String roleTitle,
}) {
  final assignedId = (membership['roleId'] ?? '').toString().trim();
  if (assignedId.isNotEmpty) return assignedId == roleId;
  final expectedTitle = roleTitle.trim().toLowerCase();
  return expectedTitle.isNotEmpty &&
      (membership['role'] ?? '').toString().trim().toLowerCase() ==
          expectedTitle;
}
