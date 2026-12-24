import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/utils/people_search_ranker.dart';

void main() {
  group('PeopleSearchRanker', () {
    test('prioritizes Arabic first-name matches over surname matches', () {
      const names = ['ياسمين محمد', 'أحمد محمد', 'محمد أحمد', 'محمد'];

      final ranked = PeopleSearchRanker.rank<String>(
        items: names,
        query: 'محمد',
        nameOf: (n) => n,
      );

      expect(ranked, [
        'محمد', // exact full-name match
        'محمد أحمد', // full-name prefix
        'ياسمين محمد', // elsewhere in name (40), preserved order
        'أحمد محمد', // elsewhere in name (40), preserved order
      ]);
    });

    test('ranks English prefixes, surnames and skills consistently', () {
      final people = [
        (name: 'Jamie Smith', skills: ['Flutter']),
        (name: 'Alex John', skills: ['Flutter']),
        (name: 'John Smith', skills: ['Dart']),
        (name: 'John', skills: ['Flutter']),
      ];
      final ranked = PeopleSearchRanker.rank(
        items: people,
        query: '  JOHN ',
        nameOf: (person) => person.name,
        secondaryFieldsOf: (person) => person.skills,
      );
      expect(ranked.map((person) => person.name), [
        'John',
        'John Smith',
        'Alex John',
      ]);
      expect(
        PeopleSearchRanker.score(rawQuery: 'joh', fullName: 'John Smith'),
        greaterThan(
          PeopleSearchRanker.score(rawQuery: 'joh', fullName: 'Alex John'),
        ),
      );
      final flutterDevelopers = people
          .where((person) => person.skills.contains('Flutter'))
          .toList();
      final filtered = PeopleSearchRanker.rank(
        items: flutterDevelopers,
        query: 'john',
        nameOf: (person) => person.name,
        secondaryFieldsOf: (person) => person.skills,
      );
      expect(filtered.map((person) => person.name), ['John', 'Alex John']);
    });

    test('matches secondary fields when name does not match', () {
      final ranked =
          PeopleSearchRanker.rank<({String name, List<String> skills})>(
            items: [
              (name: 'Sara Ali', skills: ['Flutter', 'Dart']),
              (name: 'Omar Hassan', skills: ['Python']),
            ],
            query: 'flutter',
            nameOf: (p) => p.name,
            secondaryFieldsOf: (p) => p.skills,
          );

      expect(ranked.map((e) => e.name), ['Sara Ali']);
    });
  });
}
