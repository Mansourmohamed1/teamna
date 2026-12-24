import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

/// Task statuses available from the detail screen for each project role.
///
/// Assignees may move an unfinished task between Todo and In progress.
/// Submission and review are separate operations, while Blocked and Done
/// require management access. An approved task is terminal for its assignee.
/// This mirrors the Firestore task update rules.
abstract final class TaskStatusPolicy {
  static List<ProjectTaskStatus> availableStatuses({
    required bool canManage,
    ProjectTaskStatus? currentStatus,
  }) {
    if (canManage) return ProjectTaskStatus.values;
    if (currentStatus == ProjectTaskStatus.done) return const [];
    return const [ProjectTaskStatus.todo, ProjectTaskStatus.inProgress];
  }

  /// Returns the status used by the compact subtask control.
  ///
  /// Managers can mark a subtask complete and reopen it. Assignees can move
  /// their work between todo and in progress, but completion remains a review
  /// action. A completed task is terminal for assignees, matching Firestore
  /// Rules and the normal task detail controls.
  static ProjectTaskStatus? nextSubtaskStatus({
    required bool canManage,
    required ProjectTaskStatus currentStatus,
  }) {
    if (canManage) {
      return currentStatus == ProjectTaskStatus.done
          ? ProjectTaskStatus.todo
          : ProjectTaskStatus.done;
    }
    if (currentStatus == ProjectTaskStatus.done) return null;
    return currentStatus == ProjectTaskStatus.inProgress
        ? ProjectTaskStatus.todo
        : ProjectTaskStatus.inProgress;
  }
}
