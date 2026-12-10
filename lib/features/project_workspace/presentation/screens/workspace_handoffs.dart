import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';

class WorkspaceHandoffs extends StatelessWidget {
  const WorkspaceHandoffs({
    super.key,
    required this.project,
    required this.taskCubit,
    required this.isLeader,
  });
  final ProjectWorkspaceModel project;
  final TaskCubit taskCubit;
  final bool isLeader;
  String get _userId => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
        listenWhen: (previous, current) =>
            previous.error != current.error ||
            previous.successMessage != current.successMessage,
        listener: (context, state) {
          final message = state.error ?? state.successMessage;
          if (message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                behavior: SnackBarBehavior.floating,
              ),
            );
            context.read<WorkspaceManagementCubit>().clearFeedback();
          }
        },
        builder: (context, state) => BlocBuilder<TaskCubit, TaskState>(
          bloc: taskCubit,
          builder: (context, taskState) {
            final handoffs = state.handoffs
                .where(
                  (item) =>
                      isLeader ||
                      item.initiatorId == _userId ||
                      item.receiverId == _userId,
                )
                .toList();
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDesign.padding,
                    14,
                    AppDesign.padding,
                    8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Handoffs',
                              style: TextStyles.title2.copyWith(
                                color: AppColors.primaryColor,
                              ),
                            ),
                            Text(
                              'Transfer responsibilities with a clear record.',
                              style: TextStyles.caption2.copyWith(
                                color: AppColors.greyColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: state.submitting
                            ? null
                            : () => _showCreate(
                                context,
                                state.members,
                                taskState.tasks
                                    .where(
                                      (task) =>
                                          task.assigneeId == _userId &&
                                          task.status.name != 'done',
                                    )
                                    .map((task) => task.id)
                                    .toList(),
                              ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('New'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.loading && state.handoffs.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : handoffs.isEmpty
                      ? const _EmptyHandoffs()
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            AppDesign.padding,
                            6,
                            AppDesign.padding,
                            96,
                          ),
                          itemCount: handoffs.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 9),
                          itemBuilder: (_, index) => _HandoffCard(
                            handoff: handoffs[index],
                            members: state.members,
                            project: project,
                            actorId: _userId,
                            isLeader: isLeader,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      );

  void _showCreate(
    BuildContext context,
    List<ProjectMemberProfile> members,
    List<String> activeTaskIds,
  ) {
    final title = TextEditingController();
    final description = TextEditingController();
    var type = WorkspaceHandoffType.responsibilityTransfer;
    final receivers = members
        .where((member) => member.userId != _userId)
        .toList();
    String? receiver = receivers.isEmpty ? null : receivers.first.userId;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.backgroundColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New handoff',
                      style: TextStyles.title2.copyWith(
                        color: AppColors.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'The receiver can accept, reject, or request another handoff.',
                      style: TextStyles.caption2.copyWith(
                        color: AppColors.greyColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<WorkspaceHandoffType>(
                      value: type,
                      items: WorkspaceHandoffType.values
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(
                                value == WorkspaceHandoffType.leaveProject
                                    ? 'Leave project'
                                    : 'Responsibility transfer',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setSheetState(() {
                        type = value!;
                        if (type == WorkspaceHandoffType.leaveProject) {
                          receiver = project.createdByUserId;
                        }
                      }),
                      decoration: const InputDecoration(
                        labelText: 'Handoff type',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    if (type == WorkspaceHandoffType.leaveProject) ...[
                      const SizedBox(height: 10),
                      Text(
                        activeTaskIds.isEmpty
                            ? 'You have no unfinished assigned tasks.'
                            : '${activeTaskIds.length} unfinished assigned task${activeTaskIds.length == 1 ? '' : 's'} must be reassigned before your exit can be completed.',
                        style: TextStyles.caption2.copyWith(
                          color: activeTaskIds.isEmpty
                              ? AppColors.greenColor
                              : AppColors.orangeColor,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: title,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        hintText: 'What is being handed over?',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: description,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Context and next steps',
                        hintText: 'Completed work, blockers, and links',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (type == WorkspaceHandoffType.leaveProject)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'This leave handoff will be reviewed by the primary project leader.',
                          style: TextStyles.caption2.copyWith(
                            color: AppColors.greyColor,
                            height: 1.35,
                          ),
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: receiver,
                        items: receivers
                            .map(
                              (member) => DropdownMenuItem(
                                value: member.userId,
                                child: Text(member.displayName),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setSheetState(() => receiver = value),
                        decoration: const InputDecoration(
                          labelText: 'Receiver',
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: receiver == null
                          ? null
                          : () {
                              if (title.text.trim().isEmpty ||
                                  description.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Add a title and handoff details.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              context
                                  .read<WorkspaceManagementCubit>()
                                  .createHandoff(
                                    WorkspaceHandoff(
                                      id: '',
                                      projectId: project.id,
                                      initiatorId: _userId,
                                      receiverId:
                                          type ==
                                              WorkspaceHandoffType.leaveProject
                                          ? project.createdByUserId
                                          : receiver!,
                                      type: type,
                                      title: title.text,
                                      description: description.text,
                                      status: WorkspaceHandoffStatus.pending,
                                      relatedTaskIds:
                                          type ==
                                              WorkspaceHandoffType.leaveProject
                                          ? activeTaskIds
                                          : const [],
                                    ),
                                  );
                              Navigator.pop(sheetContext);
                            },
                      child: const Text('Submit handoff'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HandoffCard extends StatelessWidget {
  const _HandoffCard({
    required this.handoff,
    required this.members,
    required this.project,
    required this.actorId,
    required this.isLeader,
  });
  final WorkspaceHandoff handoff;
  final List<ProjectMemberProfile> members;
  final ProjectWorkspaceModel project;
  final String actorId;
  final bool isLeader;
  @override
  Widget build(BuildContext context) {
    final initiator = _member(handoff.initiatorId);
    final receiver = _member(handoff.receiverId);
    final color = switch (handoff.status) {
      WorkspaceHandoffStatus.pending => AppColors.orangeColor,
      WorkspaceHandoffStatus.accepted => AppColors.greenColor,
      WorkspaceHandoffStatus.rejected => AppColors.redColor,
      WorkspaceHandoffStatus.cancelled => AppColors.greyColor,
      WorkspaceHandoffStatus.completed => AppColors.primaryColor,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  handoff.title,
                  style: TextStyles.caption.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusBadge(handoff.status, color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            handoff.description,
            style: TextStyles.caption2.copyWith(
              color: AppColors.greyColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _HandoffAvatar(member: initiator),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${initiator?.displayName ?? 'Project member'} → ${receiver?.displayName ?? 'Project member'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.lightPrimaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightPurpleColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  handoff.type == WorkspaceHandoffType.leaveProject
                      ? 'Leave'
                      : 'Transfer',
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (handoff.status == WorkspaceHandoffStatus.pending)
            _PendingActions(
              handoff: handoff,
              project: project,
              actorId: actorId,
            ),
          if (isLeader &&
              handoff.type == WorkspaceHandoffType.leaveProject &&
              handoff.status == WorkspaceHandoffStatus.accepted)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: FilledButton.tonal(
                onPressed: () => _confirmExit(context),
                child: const Text('Complete member exit'),
              ),
            ),
        ],
      ),
    );
  }

  ProjectMemberProfile? _member(String id) {
    for (final member in members) {
      if (member.userId == id) return member;
    }
    return null;
  }

  void _confirmExit(BuildContext context) => showDialog(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Complete member exit?'),
      content: const Text(
        'Reassign unfinished tasks before continuing. Membership will end; historical tasks and comments stay preserved.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(dialog);
            context.read<WorkspaceManagementCubit>().completeLeave(
              projectId: project.id,
              handoffId: handoff.id,
              actorId: actorId,
            );
          },
          child: const Text('Complete exit'),
        ),
      ],
    ),
  );
}

class _HandoffAvatar extends StatelessWidget {
  const _HandoffAvatar({this.member});
  final ProjectMemberProfile? member;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 13,
    backgroundColor: AppColors.lightPurpleColor,
    backgroundImage: member?.profile?.photoUrl?.isNotEmpty == true
        ? NetworkImage(member!.profile!.photoUrl!)
        : null,
    child: member?.profile?.photoUrl?.isNotEmpty == true
        ? null
        : Text(
            member?.displayName.substring(0, 1) ?? '?',
            style: TextStyles.caption2.copyWith(
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w800,
            ),
          ),
  );
}

class _PendingActions extends StatelessWidget {
  const _PendingActions({
    required this.handoff,
    required this.project,
    required this.actorId,
  });
  final WorkspaceHandoff handoff;
  final ProjectWorkspaceModel project;
  final String actorId;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Wrap(
      spacing: 8,
      children: [
        if (handoff.receiverId == actorId)
          OutlinedButton(
            onPressed: () =>
                context.read<WorkspaceManagementCubit>().respondToHandoff(
                  projectId: project.id,
                  handoffId: handoff.id,
                  actorId: actorId,
                  status: WorkspaceHandoffStatus.rejected,
                ),
            child: const Text('Reject'),
          ),
        if (handoff.receiverId == actorId)
          FilledButton(
            onPressed: () =>
                context.read<WorkspaceManagementCubit>().respondToHandoff(
                  projectId: project.id,
                  handoffId: handoff.id,
                  actorId: actorId,
                  status: WorkspaceHandoffStatus.accepted,
                ),
            child: const Text('Accept'),
          ),
        if (handoff.initiatorId == actorId)
          TextButton(
            onPressed: () =>
                context.read<WorkspaceManagementCubit>().respondToHandoff(
                  projectId: project.id,
                  handoffId: handoff.id,
                  actorId: actorId,
                  status: WorkspaceHandoffStatus.cancelled,
                ),
            child: const Text('Cancel'),
          ),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status, this.color);
  final WorkspaceHandoffStatus status;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      status.name,
      style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w700),
    ),
  );
}

class _EmptyHandoffs extends StatelessWidget {
  const _EmptyHandoffs();
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.sync_alt_rounded,
            size: 46,
            color: AppColors.primaryColor,
          ),
          const SizedBox(height: 10),
          Text(
            'No handoffs yet',
            style: TextStyles.body.copyWith(color: AppColors.primaryColor),
          ),
          const SizedBox(height: 4),
          Text(
            'Create a handoff when work or project membership needs a clear transition.',
            textAlign: TextAlign.center,
            style: TextStyles.caption2.copyWith(
              color: AppColors.greyColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    ),
  );
}
