import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/domain/task_status_policy.dart';

void main() {
  group('TaskStatusPolicy', () {
    test('assignees see only manually allowed progress statuses', () {
      expect(TaskStatusPolicy.availableStatuses(canManage: false), const [
        ProjectTaskStatus.todo,
        ProjectTaskStatus.inProgress,
      ]);
    });

    test('assignees cannot reopen an approved completed task', () {
      expect(
        TaskStatusPolicy.availableStatuses(
          canManage: false,
          currentStatus: ProjectTaskStatus.done,
        ),
        isEmpty,
      );
    });

    test('managers can select every task lifecycle status', () {
      expect(
        TaskStatusPolicy.availableStatuses(canManage: true),
        ProjectTaskStatus.values,
      );
    });

    test('subtask completion requires a manager review action', () {
      expect(
        TaskStatusPolicy.nextSubtaskStatus(
          canManage: false,
          currentStatus: ProjectTaskStatus.todo,
        ),
        ProjectTaskStatus.inProgress,
      );
      expect(
        TaskStatusPolicy.nextSubtaskStatus(
          canManage: false,
          currentStatus: ProjectTaskStatus.inProgress,
        ),
        ProjectTaskStatus.todo,
      );
      expect(
        TaskStatusPolicy.nextSubtaskStatus(
          canManage: false,
          currentStatus: ProjectTaskStatus.done,
        ),
        isNull,
      );
      expect(
        TaskStatusPolicy.nextSubtaskStatus(
          canManage: true,
          currentStatus: ProjectTaskStatus.todo,
        ),
        ProjectTaskStatus.done,
      );
    });
  });
}
