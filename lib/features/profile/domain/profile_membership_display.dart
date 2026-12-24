/// Display helpers for current and legacy project membership records.
/// Missing status is common in older active memberships.
bool isProfileMembershipActive(Map<String, dynamic> membership) {
  final status = (membership['status'] ?? 'active')
      .toString()
      .trim()
      .toLowerCase();
  return status != 'removed' && status != 'left' && status != 'inactive';
}

/// Formats the role shown in a profile, including legacy leadership values.
String profileMembershipRole(
  Map<String, dynamic>? membership, {
  required bool isOwner,
}) {
  final leadership = (membership?['leadershipRole'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  if (isOwner || leadership == 'leader') return 'Leader';
  if (leadership == 'coleader' ||
      leadership == 'co-leader' ||
      leadership == 'co_leader') {
    return 'Co-Leader';
  }
  final role = (membership?['role'] ?? '').toString().trim();
  return role.isEmpty ? 'Member' : role;
}
