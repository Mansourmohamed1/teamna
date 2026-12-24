import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

enum TaskDueDateFilter { all, overdue, dueSoon, upcoming, noDueDate }

extension TaskDueDateFilterX on TaskDueDateFilter {
  String get label => switch (this) {
    TaskDueDateFilter.all => 'Any date',
    TaskDueDateFilter.overdue => 'Overdue',
    TaskDueDateFilter.dueSoon => 'Due soon (3d)',
    TaskDueDateFilter.upcoming => 'Upcoming',
    TaskDueDateFilter.noDueDate => 'No due date',
  };

  bool matches(ProjectTaskModel task, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final due = task.dueDate;

    switch (this) {
      case TaskDueDateFilter.all:
        return true;
      case TaskDueDateFilter.noDueDate:
        return due == null;
      case TaskDueDateFilter.overdue:
        return due != null &&
            task.status != ProjectTaskStatus.done &&
            due.isBefore(today);
      case TaskDueDateFilter.dueSoon:
        if (due == null || task.status == ProjectTaskStatus.done) return false;
        final dueDay = DateTime(due.year, due.month, due.day);
        final diff = dueDay.difference(today).inDays;
        return diff >= 0 && diff <= 3;
      case TaskDueDateFilter.upcoming:
        if (due == null) return false;
        final dueDay = DateTime(due.year, due.month, due.day);
        return !dueDay.isBefore(today);
    }
  }
}

abstract final class TaskVisuals {
  static Color statusColor(ProjectTaskStatus status, {BuildContext? context}) =>
      switch (status) {
        ProjectTaskStatus.todo =>
          context != null && Theme.of(context).brightness == Brightness.dark
              ? context.appColors.textSecondary
              : WorkspaceTokens.slateText,
        ProjectTaskStatus.inProgress =>
          context != null && Theme.of(context).brightness == Brightness.dark
              ? context.appColors.info
              : AppColors.purple500,
        ProjectTaskStatus.inReview => AppColors.orangeColor,
        ProjectTaskStatus.blocked => AppColors.redColor,
        ProjectTaskStatus.done =>
          context != null && Theme.of(context).brightness == Brightness.dark
              ? context.appColors.success
              : AppColors.greenColor,
      };

  static Color statusSoftColor(
    ProjectTaskStatus status, {
    BuildContext? context,
  }) => switch (status) {
    ProjectTaskStatus.todo =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.selectedSurface
          : WorkspaceTokens.softSlate,
    ProjectTaskStatus.inProgress =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.info.withValues(alpha: 0.16)
          : AppColors.lightPurpleColor,
    ProjectTaskStatus.inReview =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.warning.withValues(alpha: 0.16)
          : WorkspaceTokens.softOrange,
    ProjectTaskStatus.blocked =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.error.withValues(alpha: 0.16)
          : AppColors.lighRedColor,
    ProjectTaskStatus.done =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.success.withValues(alpha: 0.16)
          : AppColors.lightGreenColor,
  };

  static IconData statusIcon(ProjectTaskStatus status) => switch (status) {
    ProjectTaskStatus.todo => Icons.radio_button_unchecked_rounded,
    ProjectTaskStatus.inProgress => Icons.timelapse_rounded,
    ProjectTaskStatus.inReview => Icons.rate_review_outlined,
    ProjectTaskStatus.blocked => Icons.block_rounded,
    ProjectTaskStatus.done => Icons.check_circle_rounded,
  };

  static String statusLabel(ProjectTaskStatus status) => switch (status) {
    ProjectTaskStatus.todo => 'To Do',
    ProjectTaskStatus.inProgress => 'In Progress',
    ProjectTaskStatus.inReview => 'In Review',
    ProjectTaskStatus.blocked => 'Blocked',
    ProjectTaskStatus.done => 'Done',
  };

  static Color priorityColor(ProjectTaskPriority priority) =>
      switch (priority) {
        ProjectTaskPriority.low => AppColors.greenColor,
        ProjectTaskPriority.medium => AppColors.purple500,
        ProjectTaskPriority.high => AppColors.orangeColor,
        ProjectTaskPriority.urgent => AppColors.redColor,
      };

  static Color prioritySoftColor(
    ProjectTaskPriority priority, {
    BuildContext? context,
  }) => switch (priority) {
    ProjectTaskPriority.low =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.success.withValues(alpha: 0.16)
          : AppColors.lightGreenColor,
    ProjectTaskPriority.medium =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.selectedSurface
          : AppColors.lightPurpleColor,
    ProjectTaskPriority.high =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.warning.withValues(alpha: 0.16)
          : WorkspaceTokens.softOrange,
    ProjectTaskPriority.urgent =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.error.withValues(alpha: 0.16)
          : AppColors.lighRedColor,
  };

  static IconData priorityIcon(ProjectTaskPriority priority) =>
      switch (priority) {
        ProjectTaskPriority.low => Icons.arrow_downward_rounded,
        ProjectTaskPriority.medium => Icons.drag_handle_rounded,
        ProjectTaskPriority.high => Icons.arrow_upward_rounded,
        ProjectTaskPriority.urgent => Icons.priority_high_rounded,
      };

  static String priorityLabel(ProjectTaskPriority priority) =>
      switch (priority) {
        ProjectTaskPriority.low => 'Low',
        ProjectTaskPriority.medium => 'Medium',
        ProjectTaskPriority.high => 'High',
        ProjectTaskPriority.urgent => 'Urgent',
      };

  static IconData typeIcon(ProjectTaskType type) => switch (type) {
    ProjectTaskType.task => Icons.check_box_outlined,
    ProjectTaskType.bug => Icons.bug_report_outlined,
    ProjectTaskType.feature => Icons.auto_awesome_outlined,
    ProjectTaskType.subtask => Icons.subdirectory_arrow_right_rounded,
  };

  static String typeLabel(ProjectTaskType type) => switch (type) {
    ProjectTaskType.task => 'Task',
    ProjectTaskType.bug => 'Bug',
    ProjectTaskType.feature => 'Feature',
    ProjectTaskType.subtask => 'Subtask',
  };

  static ProjectMemberProfile? findMember(
    List<ProjectMemberProfile> members,
    String? userId,
  ) {
    if (userId == null || userId.trim().isEmpty) return null;
    for (final member in members) {
      if (member.userId == userId) return member;
    }
    return null;
  }

  static bool isTaskOverdue(ProjectTaskModel task, {DateTime? now}) {
    final due = task.dueDate;
    if (due == null || task.status == ProjectTaskStatus.done) return false;
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.isBefore(today);
  }

  static ProjectTaskStatus? statusFromBoardFilterIndex(int? index) =>
      switch (index) {
        0 => ProjectTaskStatus.todo,
        1 => ProjectTaskStatus.inProgress,
        2 => ProjectTaskStatus.blocked,
        3 => ProjectTaskStatus.done,
        _ => null,
      };
}

class TaskAssigneePickerSheet extends StatelessWidget {
  const TaskAssigneePickerSheet({
    super.key,
    required this.members,
    required this.selectedAssigneeId,
    this.title = 'Assign Task',
  });

  final List<ProjectMemberProfile> members;
  final String? selectedAssigneeId;
  final String title;

  static Future<String?> show(
    BuildContext context, {
    required List<ProjectMemberProfile> members,
    required String? selectedAssigneeId,
    String title = 'Assign Task',
  }) {
    return showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskAssigneePickerSheet(
        members: members,
        selectedAssigneeId: selectedAssigneeId,
        title: title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeMembers = members.where((member) {
      final status = member.membership.status.trim().toLowerCase();
      return member.membership.isActive &&
          !const {'removed', 'left', 'inactive'}.contains(status);
    });
    return WorkspaceBottomSheet(
      title: title,
      subtitle: 'Choose a project member responsible for this task',
      maxHeightFactor: 0.72,
      child: Column(
        children: [
          _AssigneeOptionTile(
            name: 'Unassigned',
            subtitle: 'Leave open for assignment later',
            selected: selectedAssigneeId == null || selectedAssigneeId!.isEmpty,
            avatar: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: WorkspaceTokens.softSlate,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_off_outlined,
                size: 18.sp,
                color: WorkspaceTokens.slateText,
              ),
            ),
            onTap: () => Navigator.pop(context, ''),
          ),
          SizedBox(height: 8.h),
          ...activeMembers.map(
            (member) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: _AssigneeOptionTile(
                name: member.displayName,
                subtitle: member.subtitle.isEmpty
                    ? WorkspaceTokens.formatLabel(member.membership.role)
                    : member.subtitle,
                selected: selectedAssigneeId == member.userId,
                avatar: WorkspaceAvatar(
                  name: member.displayName,
                  initials: member.profile?.initials,
                  photoUrl: member.profile?.photoUrl,
                  size: 40.w,
                  isVerified: member.profile?.isVerified == true,
                ),
                onTap: () => Navigator.pop(context, member.userId),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssigneeOptionTile extends StatelessWidget {
  const _AssigneeOptionTile({
    required this.name,
    required this.subtitle,
    required this.selected,
    required this.avatar,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final bool selected;
  final Widget avatar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
      color: selected
          ? context.appColors.selectedSurface
          : context.appColors.card,
      borderColor: selected ? context.appColors.selected : null,
      child: Row(
        children: [
          avatar,
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.5.sp,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20.sp,
            color: selected ? AppColors.primaryColor : AppColors.blurcl,
          ),
        ],
      ),
    );
  }
}
