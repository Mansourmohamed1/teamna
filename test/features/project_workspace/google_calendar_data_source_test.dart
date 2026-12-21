import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/datasources/google_calendar_data_source.dart';

void main() {
  group('GoogleCalendarDataSource event identity', () {
    test('produces a stable valid deterministic Calendar event ID', () {
      final first = GoogleCalendarDataSource.eventIdFor(
        'project-a',
        'meeting-1',
      );
      final retry = GoogleCalendarDataSource.eventIdFor(
        'project-a',
        'meeting-1',
      );
      expect(first, retry);
      expect(first, matches(RegExp(r'^t2mna[a-v0-9]{40}$')));
      expect(
        GoogleCalendarDataSource.eventIdFor('project-b', 'meeting-1'),
        isNot(first),
      );
      expect(
        GoogleCalendarDataSource.eventIdFor('project-a', 'meeting-2'),
        isNot(first),
      );
    });
  });
}
