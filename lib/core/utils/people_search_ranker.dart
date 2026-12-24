abstract final class PeopleSearchRanker {
  static String _normalize(String input) =>
      input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Scores a person's relevance for [rawQuery].
  /// Higher score = higher priority. Returns 0 when there is no match.
  static int score({
    required String rawQuery,
    required String fullName,
    List<String> secondaryFields = const [],
  }) {
    final query = _normalize(rawQuery);
    if (query.isEmpty) return 0;

    final name = _normalize(fullName);
    if (name.isNotEmpty) {
      if (name == query) return 110;
      if (name.startsWith(query)) return 80;
      final firstName = name.split(' ').first;
      if (firstName.startsWith(query)) return 60;
      if (name.contains(query)) return 40;
    }

    for (final field in secondaryFields) {
      if (_normalize(field).contains(query)) return 20;
    }
    return 0;
  }

  /// Returns a new list sorted by descending relevance while preserving
  /// relative order for equal scores.
  static List<T> rank<T>({
    required List<T> items,
    required String query,
    required String Function(T item) nameOf,
    List<String> Function(T item)? secondaryFieldsOf,
  }) {
    if (_normalize(query).isEmpty) return List<T>.of(items);
    final indexed = items
        .asMap()
        .entries
        .map((e) {
          final s = score(
            rawQuery: query,
            fullName: nameOf(e.value),
            secondaryFields: secondaryFieldsOf?.call(e.value) ?? const [],
          );
          return (index: e.key, item: e.value, score: s);
        })
        .where((e) => e.score > 0)
        .toList();

    indexed.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.index.compareTo(b.index);
    });
    return indexed.map((e) => e.item).toList(growable: false);
  }
}
