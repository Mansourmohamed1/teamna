import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

void main() {
  group('project task value parsing', () {
    test('keeps known persisted enum values', () {
      expect(projectTaskStatusFromValue('inReview'), ProjectTaskStatus.inReview);
      expect(projectTaskTypeFromValue('bug'), ProjectTaskType.bug);
      expect(
        projectTaskPriorityFromValue('urgent'),
        ProjectTaskPriority.urgent,
      );
    });

    test('uses backwards-compatible defaults for absent or unknown values', () {
      expect(projectTaskStatusFromValue(null), ProjectTaskStatus.todo);
      expect(projectTaskTypeFromValue('legacy'), ProjectTaskType.task);
      expect(projectTaskPriorityFromValue(''), ProjectTaskPriority.medium);
    });
  });
}
