import 'package:equatable/equatable.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';

enum WorkspaceActivityType {
  taskCreated,
  taskUpdated,
  taskInProgress,
  taskInReview,
  taskBlocked,
  taskCompleted,
  taskArchived,
  memberJoined,
}

class WorkspaceActivityItem extends Equatable {
  final String id;
  final WorkspaceActivityType type;
  final String actionDescription;
  final String subjectTitle;
  final String? actorName;
  final DateTime timestamp;
  final WorkspaceTaskModel? task;

  const WorkspaceActivityItem({
    required this.id,
    required this.type,
    required this.actionDescription,
    required this.subjectTitle,
    this.actorName,
    required this.timestamp,
    this.task,
  });

  @override
  List<Object?> get props => [
    id,
    type,
    actionDescription,
    subjectTitle,
    actorName,
    timestamp,
    task,
  ];
}
