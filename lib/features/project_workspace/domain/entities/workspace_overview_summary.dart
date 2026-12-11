import 'package:equatable/equatable.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member_profile.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/domain/entities/workspace_activity_item.dart';

class WorkspaceOverviewSummary extends Equatable {
  final ProjectWorkspaceModel project;
  final bool isLeader;
  final String currentUserId;
  final String currentUserRoleLabel;
  final List<WorkspaceMemberProfile> members;
  final int totalMembersCount;
  final int totalSeatsCount;

  /// Populated strictly for Leaders; always 0 for Developers.
  final int pendingApplicationsCount;

  final int totalActiveTasks;
  final int completedActiveTasks;
  final int remainingActiveTasks;
  final double completionPercentage;

  final int todoCount;
  final int inProgressCount;
  final int inReviewCount;
  final int blockedCount;
  final int doneCount;

  final List<WorkspaceTaskModel> overdueTasks;
  final List<WorkspaceTaskModel> blockedTasks;
  final List<WorkspaceTaskModel> dueSoonTasks;
  final WorkspaceTaskModel? nextDueTask;

  /// Developer-only contribution to total project active tasks (null if unavailable or leader).
  final double? developerContributionPercentage;
  final int? projectTotalActiveTasksForContribution;

  final List<WorkspaceActivityItem> recentActivities;
  final String contextualProgressMessage;

  const WorkspaceOverviewSummary({
    required this.project,
    required this.isLeader,
    required this.currentUserId,
    required this.currentUserRoleLabel,
    required this.members,
    required this.totalMembersCount,
    required this.totalSeatsCount,
    required this.pendingApplicationsCount,
    required this.totalActiveTasks,
    required this.completedActiveTasks,
    required this.remainingActiveTasks,
    required this.completionPercentage,
    required this.todoCount,
    required this.inProgressCount,
    required this.inReviewCount,
    required this.blockedCount,
    required this.doneCount,
    required this.overdueTasks,
    required this.blockedTasks,
    required this.dueSoonTasks,
    this.nextDueTask,
    this.developerContributionPercentage,
    this.projectTotalActiveTasksForContribution,
    required this.recentActivities,
    required this.contextualProgressMessage,
  });

  bool get hasAttentionItems =>
      overdueTasks.isNotEmpty ||
      blockedTasks.isNotEmpty ||
      dueSoonTasks.isNotEmpty;

  factory WorkspaceOverviewSummary.compute({
    required ProjectWorkspaceModel project,
    required List<WorkspaceTaskModel> tasks,
    required List<WorkspaceMemberProfile> members,
    required String currentUserId,
    required bool isLeader,
    int pendingApplicationsCount = 0,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();

    final sortedMembers = [...members]
      ..sort((a, b) {
        if (a.isLeader != b.isLeader) return a.isLeader ? -1 : 1;
        return a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
      });

    final currentMember = sortedMembers
        .cast<WorkspaceMemberProfile?>()
        .firstWhere((m) => m?.userId == currentUserId, orElse: () => null);

    final roleLabel = isLeader
        ? 'Leader'
        : (currentMember != null && currentMember.projectRole.trim().isNotEmpty
              ? currentMember.formattedRole
              : 'Developer');

    final totalSeats = project.requiredRoles.values.fold<int>(
      0,
      (sum, role) => sum + role.totalSeats,
    );

    // Scope tasks strictly to the active project and exclude archived tasks
    // from completion and active status counts.
    final projectScopedTasks = tasks
        .where((t) => t.projectId.isEmpty || t.projectId == project.id)
        .toList();
    final activeProjectTasks = projectScopedTasks
        .where((t) => !t.isArchived)
        .toList();
    final scopedTasks = isLeader
        ? activeProjectTasks
        : activeProjectTasks
              .where((t) => t.isAssignedTo(currentUserId))
              .toList();

    int todo = 0;
    int inProgress = 0;
    int inReview = 0;
    int blocked = 0;
    int done = 0;

    for (final task in scopedTasks) {
      switch (task.status) {
        case WorkspaceTaskStatus.todo:
          todo++;
          break;
        case WorkspaceTaskStatus.inProgress:
          inProgress++;
          break;
        case WorkspaceTaskStatus.inReview:
          inReview++;
          break;
        case WorkspaceTaskStatus.blocked:
          blocked++;
          break;
        case WorkspaceTaskStatus.done:
          done++;
          break;
      }
    }

    final totalActive = scopedTasks.length;
    final completedActive = done;
    final remainingActive = totalActive - completedActive;
    final completionPct = totalActive > 0
        ? (completedActive / totalActive) * 100.0
        : 0.0;

    final overdue = scopedTasks.where((t) => t.isOverdue(referenceNow)).toList()
      ..sort(_compareDueDates);
    final blockedList =
        scopedTasks
            .where((t) => t.status == WorkspaceTaskStatus.blocked)
            .toList()
          ..sort(_compareUpdatedDesc);
    final dueSoon = scopedTasks.where((t) => t.isDueSoon(referenceNow)).toList()
      ..sort(_compareDueDates);

    final upcomingWithDueDate =
        scopedTasks
            .where(
              (t) =>
                  t.status != WorkspaceTaskStatus.done &&
                  t.dueDate != null &&
                  !t.isOverdue(referenceNow),
            )
            .toList()
          ..sort(_compareDueDates);
    final nextDue = upcomingWithDueDate.isNotEmpty
        ? upcomingWithDueDate.first
        : null;

    double? devContributionPct;
    int? projectActiveForContribution;
    if (!isLeader && activeProjectTasks.isNotEmpty) {
      projectActiveForContribution = activeProjectTasks.length;
      devContributionPct =
          (completedActive / activeProjectTasks.length) * 100.0;
    }

    final memberById = {
      for (final member in sortedMembers) member.userId: member,
    };

    final activityTasks = isLeader
        ? projectScopedTasks
        : projectScopedTasks
              .where((t) => t.isAssignedTo(currentUserId))
              .toList();

    final activities = _buildActivities(
      tasks: activityTasks,
      members: isLeader ? sortedMembers : const [],
      memberById: memberById,
    );

    final progressMessage = _buildContextualMessage(
      isLeader: isLeader,
      totalActive: totalActive,
      completedActive: completedActive,
      blockedCount: blocked,
      overdueCount: overdue.length,
    );

    return WorkspaceOverviewSummary(
      project: project,
      isLeader: isLeader,
      currentUserId: currentUserId,
      currentUserRoleLabel: roleLabel,
      members: sortedMembers,
      totalMembersCount: sortedMembers.isNotEmpty
          ? sortedMembers.length
          : project.members.length,
      totalSeatsCount: totalSeats > 0 ? totalSeats : project.totalOpenSeats,
      pendingApplicationsCount: isLeader ? pendingApplicationsCount : 0,
      totalActiveTasks: totalActive,
      completedActiveTasks: completedActive,
      remainingActiveTasks: remainingActive,
      completionPercentage: completionPct,
      todoCount: todo,
      inProgressCount: inProgress,
      inReviewCount: inReview,
      blockedCount: blocked,
      doneCount: done,
      overdueTasks: overdue,
      blockedTasks: blockedList,
      dueSoonTasks: dueSoon,
      nextDueTask: nextDue,
      developerContributionPercentage: devContributionPct,
      projectTotalActiveTasksForContribution: projectActiveForContribution,
      recentActivities: activities,
      contextualProgressMessage: progressMessage,
    );
  }

  static int _compareDueDates(WorkspaceTaskModel a, WorkspaceTaskModel b) {
    final aDue = a.dueDate;
    final bDue = b.dueDate;
    if (aDue == null && bDue == null) return 0;
    if (aDue == null) return 1;
    if (bDue == null) return -1;
    return aDue.compareTo(bDue);
  }

  static int _compareUpdatedDesc(WorkspaceTaskModel a, WorkspaceTaskModel b) {
    final aTime =
        a.latestActivityTime ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bTime =
        b.latestActivityTime ?? DateTime.fromMillisecondsSinceEpoch(0);
    return bTime.compareTo(aTime);
  }

  static List<WorkspaceActivityItem> _buildActivities({
    required List<WorkspaceTaskModel> tasks,
    required List<WorkspaceMemberProfile> members,
    required Map<String, WorkspaceMemberProfile> memberById,
  }) {
    final items = <WorkspaceActivityItem>[];

    for (final task in tasks) {
      final timestamp = task.latestActivityTime;
      if (timestamp == null) continue;

      final actorId = task.updatedBy.isNotEmpty
          ? task.updatedBy
          : (task.assigneeId.isNotEmpty ? task.assigneeId : task.createdBy);
      final resolvedActor = task.updatedByName.isNotEmpty
          ? task.updatedByName
          : (memberById[actorId]?.resolvedName ??
                (task.assigneeName.isNotEmpty && actorId == task.assigneeId
                    ? task.assigneeName
                    : null));

      final WorkspaceActivityType type;
      final String description;

      if (task.isArchived) {
        type = WorkspaceActivityType.taskArchived;
        description = 'Task archived';
      } else {
        final isCreationOnly =
            task.updatedAt == null &&
            task.completedAt == null &&
            task.status == WorkspaceTaskStatus.todo;
        if (isCreationOnly) {
          type = WorkspaceActivityType.taskCreated;
          description = 'Task created';
        } else {
          switch (task.status) {
            case WorkspaceTaskStatus.done:
              type = WorkspaceActivityType.taskCompleted;
              description = 'Completed task';
              break;
            case WorkspaceTaskStatus.blocked:
              type = WorkspaceActivityType.taskBlocked;
              description = task.blockerReason.isNotEmpty
                  ? 'Marked blocked · ${task.blockerReason}'
                  : 'Marked task as blocked';
              break;
            case WorkspaceTaskStatus.inReview:
              type = WorkspaceActivityType.taskInReview;
              description = 'Moved to In Review';
              break;
            case WorkspaceTaskStatus.inProgress:
              type = WorkspaceActivityType.taskInProgress;
              description = 'Moved to In Progress';
              break;
            case WorkspaceTaskStatus.todo:
              type = WorkspaceActivityType.taskUpdated;
              description = 'Task updated';
              break;
          }
        }
      }

      items.add(
        WorkspaceActivityItem(
          id: 'task_${task.id}',
          type: type,
          actionDescription: description,
          subjectTitle: task.title.isNotEmpty ? task.title : 'Untitled task',
          actorName: resolvedActor,
          timestamp: timestamp,
          task: task,
        ),
      );
    }

    for (final member in members) {
      final joinedAt = member.joinedAt;
      if (joinedAt == null) continue;
      items.add(
        WorkspaceActivityItem(
          id: 'member_${member.userId}',
          type: WorkspaceActivityType.memberJoined,
          actionDescription: member.isLeader
              ? 'Created project workspace'
              : 'Joined as ${member.formattedRole}',
          subjectTitle: member.displayName,
          actorName: member.resolvedName,
          timestamp: joinedAt,
        ),
      );
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items.take(8).toList();
  }

  static String _buildContextualMessage({
    required bool isLeader,
    required int totalActive,
    required int completedActive,
    required int blockedCount,
    required int overdueCount,
  }) {
    if (totalActive == 0) {
      return isLeader
          ? 'No active tasks yet. Tasks added to this project will appear here.'
          : 'No tasks assigned to you yet. Assigned tasks will appear here.';
    }
    if (completedActive == totalActive) {
      return isLeader
          ? 'All active project tasks are complete.'
          : 'All of your assigned tasks are complete.';
    }
    if (blockedCount > 0) {
      final noun = blockedCount == 1 ? 'task is' : 'tasks are';
      return '$blockedCount $noun currently blocked and may need attention.';
    }
    if (overdueCount > 0) {
      final noun = overdueCount == 1 ? 'task is' : 'tasks are';
      return '$overdueCount $noun past due date.';
    }
    final remaining = totalActive - completedActive;
    final noun = remaining == 1 ? 'task' : 'tasks';
    return '$remaining active $noun remaining to finish.';
  }

  @override
  List<Object?> get props => [
    project,
    isLeader,
    currentUserId,
    currentUserRoleLabel,
    members,
    totalMembersCount,
    totalSeatsCount,
    pendingApplicationsCount,
    totalActiveTasks,
    completedActiveTasks,
    remainingActiveTasks,
    completionPercentage,
    todoCount,
    inProgressCount,
    inReviewCount,
    blockedCount,
    doneCount,
    overdueTasks,
    blockedTasks,
    dueSoonTasks,
    nextDueTask,
    developerContributionPercentage,
    projectTotalActiveTasksForContribution,
    recentActivities,
    contextualProgressMessage,
  ];
}
