import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class HandoffVisuals {
  static Color statusColor(
    WorkspaceHandoffStatus status, {
    BuildContext? context,
  }) => switch (status) {
    WorkspaceHandoffStatus.pending => AppColors.orangeColor,
    WorkspaceHandoffStatus.accepted => AppColors.greenColor,
    WorkspaceHandoffStatus.rejected => AppColors.redColor,
    WorkspaceHandoffStatus.cancelled =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.textSecondary
          : AppColors.greyColor,
    WorkspaceHandoffStatus.completed =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.selected
          : AppColors.primaryColor,
  };

  static Color statusSoftColor(
    WorkspaceHandoffStatus status, {
    BuildContext? context,
  }) => switch (status) {
    WorkspaceHandoffStatus.pending =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.warning.withValues(alpha: 0.16)
          : WorkspaceTokens.softOrange,
    WorkspaceHandoffStatus.accepted =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.success.withValues(alpha: 0.16)
          : AppColors.lightGreenColor,
    WorkspaceHandoffStatus.rejected =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.error.withValues(alpha: 0.16)
          : AppColors.lighRedColor,
    WorkspaceHandoffStatus.cancelled =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.selectedSurface
          : WorkspaceTokens.softSlate,
    WorkspaceHandoffStatus.completed =>
      context != null && Theme.of(context).brightness == Brightness.dark
          ? context.appColors.selectedSurface
          : AppColors.lightPurpleColor,
  };

  static IconData statusIcon(WorkspaceHandoffStatus status) => switch (status) {
    WorkspaceHandoffStatus.pending => Icons.schedule_rounded,
    WorkspaceHandoffStatus.accepted => Icons.check_circle_outline_rounded,
    WorkspaceHandoffStatus.rejected => Icons.cancel_outlined,
    WorkspaceHandoffStatus.cancelled => Icons.remove_circle_outline_rounded,
    WorkspaceHandoffStatus.completed => Icons.verified_rounded,
  };

  static String statusLabel(WorkspaceHandoffStatus status) => switch (status) {
    WorkspaceHandoffStatus.pending => 'Pending',
    WorkspaceHandoffStatus.accepted => 'Accepted',
    WorkspaceHandoffStatus.rejected => 'Rejected',
    WorkspaceHandoffStatus.cancelled => 'Cancelled',
    WorkspaceHandoffStatus.completed => 'Completed',
  };

  static String typeLabel(WorkspaceHandoffType type) => switch (type) {
    WorkspaceHandoffType.responsibilityTransfer => 'Responsibility Transfer',
    WorkspaceHandoffType.leaveProject => 'Leave Project',
  };
}

class HandoffDetailsSheet extends StatelessWidget {
  const HandoffDetailsSheet({
    super.key,
    required this.handoff,
    required this.project,
    required this.members,
    required this.tasks,
    required this.actorId,
    required this.isLeader,
    required this.submitting,
    required this.onRespond,
    required this.onCompleteLeave,
  });

  final WorkspaceHandoff handoff;
  final ProjectWorkspaceModel project;
  final List<ProjectMemberProfile> members;
  final List<ProjectTaskModel> tasks;
  final String actorId;
  final bool isLeader;
  final bool submitting;
  final Future<void> Function(WorkspaceHandoffStatus status, String? reason)
  onRespond;
  final VoidCallback onCompleteLeave;

  static Future<void> show(
    BuildContext context, {
    required WorkspaceHandoff handoff,
    required ProjectWorkspaceModel project,
    required List<ProjectMemberProfile> members,
    required List<ProjectTaskModel> tasks,
    required String actorId,
    required bool isLeader,
    required bool submitting,
    required Future<void> Function(
      WorkspaceHandoffStatus status,
      String? reason,
    )
    onRespond,
    required VoidCallback onCompleteLeave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HandoffDetailsSheet(
        handoff: handoff,
        project: project,
        members: members,
        tasks: tasks,
        actorId: actorId,
        isLeader: isLeader,
        submitting: submitting,
        onRespond: onRespond,
        onCompleteLeave: onCompleteLeave,
      ),
    );
  }

  ProjectMemberProfile? _findMember(String userId) {
    for (final m in members) {
      if (m.userId == userId) return m;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final initiator = _findMember(handoff.initiatorId);
    final receiver = _findMember(handoff.receiverId);
    final relatedTasks = tasks
        .where((t) => handoff.relatedTaskIds.contains(t.id))
        .toList();
    final unfinishedCount = relatedTasks
        .where((t) => t.status != ProjectTaskStatus.done)
        .length;

    final canReceiverRespond =
        handoff.status == WorkspaceHandoffStatus.pending &&
        handoff.receiverId == actorId;
    final canInitiatorCancel =
        handoff.status == WorkspaceHandoffStatus.pending &&
        handoff.initiatorId == actorId;
    final canCompleteExit =
        isLeader &&
        project.createdByUserId == actorId &&
        handoff.type == WorkspaceHandoffType.leaveProject &&
        handoff.status == WorkspaceHandoffStatus.accepted;

    return WorkspaceBottomSheet(
      title: 'Handoff Details',
      subtitle: HandoffVisuals.typeLabel(handoff.type),
      footer: (canReceiverRespond || canInitiatorCancel || canCompleteExit)
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (canReceiverRespond)
                  Row(
                    children: [
                      Expanded(
                        child: WorkspaceDangerButton(
                          label: 'Reject',
                          compact: true,
                          isLoading: submitting,
                          onPressed: () async {
                            Navigator.pop(context);
                            await onRespond(
                              WorkspaceHandoffStatus.rejected,
                              null,
                            );
                          },
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: WorkspacePrimaryButton(
                          label: 'Accept',
                          compact: true,
                          isLoading: submitting,
                          onPressed: () async {
                            Navigator.pop(context);
                            await onRespond(
                              WorkspaceHandoffStatus.accepted,
                              null,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                if (canInitiatorCancel) ...[
                  if (canReceiverRespond) SizedBox(height: 8.h),
                  WorkspaceSecondaryButton(
                    label: 'Cancel Handoff Request',
                    compact: true,
                    foregroundColor: AppColors.redColor,
                    isLoading: submitting,
                    onPressed: () async {
                      Navigator.pop(context);
                      await onRespond(WorkspaceHandoffStatus.cancelled, null);
                    },
                  ),
                ],
                if (canCompleteExit)
                  WorkspacePrimaryButton(
                    label: 'Complete Member Exit',
                    icon: Icons.exit_to_app_rounded,
                    compact: true,
                    isLoading: submitting,
                    onPressed: () {
                      Navigator.pop(context);
                      onCompleteLeave();
                    },
                  ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              WorkspaceStatusBadge(
                label: HandoffVisuals.statusLabel(handoff.status),
                color: HandoffVisuals.statusColor(
                  handoff.status,
                  context: context,
                ),
                backgroundColor: HandoffVisuals.statusSoftColor(
                  handoff.status,
                  context: context,
                ),
                icon: HandoffVisuals.statusIcon(handoff.status),
              ),
              WorkspaceTagPill(
                label: HandoffVisuals.typeLabel(handoff.type),
                icon: handoff.type == WorkspaceHandoffType.leaveProject
                    ? Icons.exit_to_app_rounded
                    : Icons.swap_horiz_rounded,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            handoff.title.trim().isEmpty
                ? 'Untitled Handoff'
                : handoff.title.trim(),
            style: WorkspaceTokens.headingStyle(
              context: context,
              fontSize: 17.sp,
            ),
          ),
          SizedBox(height: 8.h),
          WorkspaceSurface(
            elevated: false,
            padding: EdgeInsets.all(14.w),
            color: WorkspaceTokens.softSurfaceTint,
            child: Text(
              handoff.description.trim().isEmpty
                  ? 'No context provided.'
                  : handoff.description.trim(),
              style: WorkspaceTokens.bodyStyle(
                context: context,
                fontSize: 13.sp,
              ),
            ),
          ),
          if ((handoff.reason ?? '').trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.lighRedColor.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                'Note: ${handoff.reason!.trim()}',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: AppColors.redColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          SizedBox(height: 14.h),
          WorkspaceSurface(
            elevated: false,
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WorkspaceSectionHeader(title: 'Participants'),
                SizedBox(height: 12.h),
                _PersonTile(roleLabel: 'Requester', member: initiator),
                SizedBox(height: 10.h),
                _PersonTile(roleLabel: 'Recipient', member: receiver),
              ],
            ),
          ),
          if (handoff.relatedTaskIds.isNotEmpty) ...[
            SizedBox(height: 14.h),
            WorkspaceSurface(
              elevated: false,
              padding: EdgeInsets.all(14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WorkspaceSectionHeader(
                    title: 'Related Tasks',
                    count: handoff.relatedTaskIds.length,
                    subtitle:
                        handoff.type == WorkspaceHandoffType.leaveProject &&
                            unfinishedCount > 0
                        ? '$unfinishedCount unfinished task${unfinishedCount == 1 ? '' : 's'} must be reassigned before completing exit'
                        : null,
                  ),
                  SizedBox(height: 10.h),
                  if (relatedTasks.isEmpty)
                    Text(
                      '${handoff.relatedTaskIds.length} linked task(s) are no longer active on the board.',
                      style: WorkspaceTokens.captionStyle(context: context),
                    )
                  else
                    ...relatedTasks.map(
                      (task) => Padding(
                        padding: EdgeInsets.only(bottom: 7.h),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.w,
                            vertical: 9.h,
                          ),
                          decoration: BoxDecoration(
                            color: WorkspaceTokens.softSurfaceTint,
                            borderRadius: BorderRadius.circular(11.r),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: WorkspaceTokens.cardTitleStyle(
                                    context: context,
                                    fontSize: 12.5.sp,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              WorkspaceStatusBadge(
                                label: TaskVisuals.statusLabel(task.status),
                                color: TaskVisuals.statusColor(task.status),
                                backgroundColor: TaskVisuals.statusSoftColor(
                                  task.status,
                                  context: context,
                                ),
                                compact: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(height: 14.h),
          WorkspaceSurface(
            elevated: false,
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WorkspaceSectionHeader(title: 'Timeline'),
                SizedBox(height: 12.h),
                WorkspaceTimelineItem(
                  title: 'Handoff submitted',
                  subtitle: 'By ${initiator?.displayName ?? 'Project member'}',
                  meta: handoff.createdAt != null
                      ? WorkspaceTokens.formatShortDate(handoff.createdAt!)
                      : 'Pending timestamp',
                  icon: Icons.send_rounded,
                  isLast:
                      handoff.respondedAt == null &&
                      handoff.status == WorkspaceHandoffStatus.pending,
                ),
                if (handoff.respondedAt != null ||
                    handoff.status != WorkspaceHandoffStatus.pending)
                  WorkspaceTimelineItem(
                    title:
                        'Status: ${HandoffVisuals.statusLabel(handoff.status)}',
                    subtitle: (handoff.reason ?? '').trim().isNotEmpty
                        ? handoff.reason!.trim()
                        : null,
                    meta: handoff.respondedAt != null
                        ? WorkspaceTokens.formatShortDate(handoff.respondedAt!)
                        : (handoff.updatedAt != null
                              ? WorkspaceTokens.formatShortDate(
                                  handoff.updatedAt!,
                                )
                              : null),
                    icon: HandoffVisuals.statusIcon(handoff.status),
                    color: HandoffVisuals.statusColor(
                      handoff.status,
                      context: context,
                    ),
                    isLast: true,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.roleLabel, required this.member});

  final String roleLabel;
  final ProjectMemberProfile? member;

  @override
  Widget build(BuildContext context) {
    final name = member?.displayName ?? 'Project member';
    return Row(
      children: [
        WorkspaceAvatar(
          name: name,
          initials: member?.profile?.initials,
          photoUrl: member?.profile?.photoUrl,
          size: 36.w,
        ),
        SizedBox(width: 10.w),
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
                  fontSize: 13.sp,
                ),
              ),
              Text(
                member?.subtitle.isNotEmpty == true
                    ? member!.subtitle
                    : 'Team member',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  fontSize: 11.sp,
                ),
              ),
            ],
          ),
        ),
        WorkspaceTagPill(
          label: roleLabel,
          color: WorkspaceTokens.slateText,
          backgroundColor: WorkspaceTokens.softSlate,
        ),
      ],
    );
  }
}
