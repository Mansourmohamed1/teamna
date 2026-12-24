import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/home/presentation/widgets/debounced_people_query.dart';

void main() {
  testWidgets('only publishes the latest query after typing stops', (
    tester,
  ) async {
    final query = DebouncedPeopleQuery();
    final values = <String>[];
    query.addListener(() => values.add(query.value));
    query.update('Mo');
    await tester.pump(const Duration(milliseconds: 150));
    query.update('Mohamed');
    await tester.pump(const Duration(milliseconds: 249));
    expect(values, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(values, ['Mohamed']);
    query.update('Other');
    query.update('');
    expect(values, ['Mohamed', '']);
    query.update('Pending');
    query.dispose();
    await tester.pump(const Duration(seconds: 1));
    expect(values, ['Mohamed', '']);
  });
}
