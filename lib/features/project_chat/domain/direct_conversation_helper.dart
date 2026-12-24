abstract final class DirectConversationHelper {
  /// Returns a deterministic conversation ID for two distinct users.
  /// Throws [ArgumentError] if either UID is empty or both UIDs are equal.
  static String deterministicId(String uidA, String uidB) {
    final a = uidA.trim();
    final b = uidB.trim();
    if (a.isEmpty || b.isEmpty) {
      throw ArgumentError('Participant UIDs must not be empty.');
    }
    if (a == b) {
      throw ArgumentError('Cannot start a direct conversation with yourself.');
    }
    final sorted = [a, b]..sort();
    return 'dm_${sorted[0]}_${sorted[1]}';
  }
}
