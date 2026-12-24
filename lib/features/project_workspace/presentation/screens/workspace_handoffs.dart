import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/handoff_details_sheet.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class WorkspaceHandoffs extends StatefulWidget {
  const WorkspaceHandoffs({
    super.key,
    required this.project,
    required this.taskCubit,
    required this.isLeader,
    this.currentUserId,
  });

  final ProjectWorkspaceModel project;
  final TaskCubit taskCubit;
  final bool isLeader;
  final String? currentUserId;

  @override
  State<WorkspaceHandoffs> createState() => _WorkspaceHandoffsState();
}

class _WorkspaceHandoffsState extends State<WorkspaceHandoffs> {
  WorkspaceHandoffStatus? _statusFilter;

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
      listenWhen: (previous, current) =>
          previous.error != current.error ||
          previous.successMessage != current.successMessage,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent == false) return;
        final message = state.error ?? state.successMessage;
        if (message != null) {
          AppToast.showToast(
            context: context,
            title: state.error != null
                ? 'Handoff update failed'
                : 'Handoff updated',
            description: message,
            type: state.error != null
                ? ToastificationType.error
                : ToastificationType.success,
          );
          context.read<WorkspaceManagementCubit>().clearFeedback();
        }
      },
      builder: (context, state) => BlocBuilder<TaskCubit, TaskState>(
        bloc: widget.taskCubit,
        builder: (context, taskState) {
          final visibleHandoffs = state.handoffs
              .where(
                (item) =>
                    widget.isLeader ||
                    item.initiatorId == _userId ||
                    item.receiverId == _userId,
              )
              .toList();

          final pendingCount = visibleHandoffs
              .where((h) => h.status == WorkspaceHandoffStatus.pending)
              .length;

          final filteredHandoffs = visibleHandoffs
              .where((h) => _statusFilter == null || h.status == _statusFilter)
              .toList();

          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDesign.padding,
                  14.h,
                  AppDesign.padding,
                  10.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WorkspaceSectionHeader(
                      title: 'Handoffs',
                      subtitle: 'Coordinate task transfers and structured project exits',
                      count: pendingCount > 0 ? pendingCount : null,
                      trailing: WorkspacePrimaryButton(
                        label: 'New',
                        icon: Icons.add_rounded,
                        compact: true,
                        fullWidth: false,
                        isLoading: state.submitting,
                        onPressed: () => _showCreate(
                          context,
                          state.members,
                          taskState.tasks,
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    WorkspaceFilterPillBar<WorkspaceHandoffStatus?>(
                      selectedValue: _statusFilter,
                      onSelected: (value) =>
                          setState(() => _statusFilter = value),
                      items: [
                        WorkspaceFilterItem<WorkspaceHandoffStatus?>(
                          value: null,
                          label: 'All',
                          count: visibleHandoffs.length,
                        ),
                        ...WorkspaceHandoffStatus.values.map(
                          (status) =>
                              WorkspaceFilterItem<WorkspaceHandoffStatus?>(
                                value: status,
                                label: HandoffVisuals.statusLabel(status),
                                count: visibleHandoffs
                                    .where((h) => h.status == status)
                                    .length,
                                dotColor: HandoffVisuals.statusColor(
                                  status,
                                  context: context,
                                ),
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.loading && state.handoffs.isEmpty
                    ? WorkspaceLoadingSkeleton(
                        padding: EdgeInsets.fromLTRB(
                          AppDesign.padding,
                          4.h,
                          AppDesign.padding,
                          96.h,
                        ),
                      )
                    : filteredHandoffs.isEmpty
                    ? ListView(
                        padding: EdgeInsets.all(AppDesign.padding),
                        children: [
                          SizedBox(height: 18.h),
                          WorkspaceEmptyState(
                            icon: Icons.sync_alt_rounded,
                            title: _statusFilter == null
                                ? 'No Handoffs Yet'
                                : 'No ${HandoffVisuals.statusLabel(_statusFilter!)} Handoffs',
                            subtitle: _statusFilter == null
                                ? 'Create a handoff when transferring responsibilities or requesting to leave this project.'
                                : 'Try switching status filters or creating a new handoff.',
                            actionLabel: _statusFilter == null
                                ? 'Create Handoff'
                                : 'Show All',
                            onAction: _statusFilter == null
                                ? () => _showCreate(
                                    context,
                                    state.members,
                                    taskState.tasks,
                                  )
                                : () => setState(() => _statusFilter = null),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          AppDesign.padding,
                          4.h,
                          AppDesign.padding,
                          96.h,
                        ),
                        itemCount: filteredHandoffs.length,
                        separatorBuilder: (_, _) => SizedBox(height: 12.h),
                        itemBuilder: (_, index) => _HandoffCard(
                          handoff: filteredHandoffs[index],
                          members: state.members,
                          tasks: taskState.tasks,
                          project: widget.project,
                          actorId: _userId,
                          isLeader: widget.isLeader,
                          submitting: state.submitting,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showCreate(
    BuildContext context,
    List<ProjectMemberProfile> members,
    List<ProjectTaskModel> projectTasks,
  ) {
    final cubit = context.read<WorkspaceManagementCubit>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _CreateHandoffSheet(
          project: widget.project,
          userId: _userId,
          members: members,
          projectTasks: projectTasks,
          onCompleted: (message) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CreateHandoffSheet extends StatefulWidget {
  const _CreateHandoffSheet({
    required this.project,
    required this.userId,
    required this.members,
    required this.projectTasks,
    required this.onCompleted,
  });

  final ProjectWorkspaceModel project;
  final String userId;
  final List<ProjectMemberProfile> members;
  final List<ProjectTaskModel> projectTasks;
  final ValueChanged<String> onCompleted;

  @override
  State<_CreateHandoffSheet> createState() => _CreateHandoffSheetState();
}

class _CreateHandoffSheetState extends State<_CreateHandoffSheet> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  WorkspaceHandoffType _type = WorkspaceHandoffType.responsibilityTransfer;
  late final List<ProjectMemberProfile> _receivers = widget.members
      .where((m) => m.userId != widget.userId)
      .toList();
  late String? _receiverId = _receivers.isEmpty
      ? null
      : _receivers.first.userId;
  final Set<String> _selectedTaskIds = {};
  String? _validationError;

  bool get _isPrimaryLeader => widget.project.createdByUserId == widget.userId;

  List<ProjectTaskModel> get _myUnfinishedTasks => widget.projectTasks
      .where(
        (t) =>
            t.assigneeId == widget.userId && t.status != ProjectTaskStatus.done,
      )
      .toList();

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context
        .watch<WorkspaceManagementCubit>()
        .state
        .submitting;
    final blockedPrimaryLeaderLeave =
        _type == WorkspaceHandoffType.leaveProject && _isPrimaryLeader;

    return PopScope(
      canPop: !submitting,
      child: WorkspaceBottomSheet(
        title: 'New Handoff',
        subtitle:
            'Create a documented transition for ${widget.project.projectName}',
        footer: Row(
          children: [
            Expanded(
              child: WorkspaceSecondaryButton(
                label: 'Cancel',
                compact: true,
                isLoading: submitting,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              flex: 2,
              child: WorkspacePrimaryButton(
                label: _type == WorkspaceHandoffType.leaveProject
                    ? 'Submit Leave Request'
                    : 'Submit Handoff',
                compact: true,
                isLoading: submitting,
                onPressed:
                    blockedPrimaryLeaderLeave ||
                        (_type == WorkspaceHandoffType.responsibilityTransfer &&
                            _receiverId == null)
                    ? null
                    : _submit,
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_validationError != null) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(11.w),
                decoration: BoxDecoration(
                  color: AppColors.lighRedColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  _validationError!,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: AppColors.redColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
            ],
            Text(
              'Handoff Type',
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: _TypeCard(
                    icon: Icons.swap_horiz_rounded,
                    label: 'Transfer Work',
                    selected:
                        _type == WorkspaceHandoffType.responsibilityTransfer,
                    onTap: () => setState(() {
                      _type = WorkspaceHandoffType.responsibilityTransfer;
                      _receiverId ??= _receivers.isEmpty
                          ? null
                          : _receivers.first.userId;
                    }),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _TypeCard(
                    icon: Icons.exit_to_app_rounded,
                    label: 'Leave Project',
                    selected: _type == WorkspaceHandoffType.leaveProject,
                    onTap: () => setState(() {
                      _type = WorkspaceHandoffType.leaveProject;
                    }),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            if (blockedPrimaryLeaderLeave)
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: AppColors.lighRedColor,
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Text(
                  'Primary project leaders cannot leave through a leave handoff until leadership transfer is supported.',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: AppColors.redColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else if (_type == WorkspaceHandoffType.leaveProject) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: _myUnfinishedTasks.isEmpty
                      ? AppColors.lightGreenColor
                      : WorkspaceTokens.softOrange,
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _myUnfinishedTasks.isEmpty
                          ? Icons.check_circle_outline_rounded
                          : Icons.warning_amber_rounded,
                      size: 18.sp,
                      color: _myUnfinishedTasks.isEmpty
                          ? AppColors.greenColor
                          : AppColors.orangeColor,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        _myUnfinishedTasks.isEmpty
                            ? 'You have no unfinished assigned tasks. The primary leader will review your exit request.'
                            : '${_myUnfinishedTasks.length} unfinished assigned task${_myUnfinishedTasks.length == 1 ? '' : 's'} will be linked and must be reassigned before your exit can be completed.',
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ).copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
            ] else ...[
              Text(
                'Recipient',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 8.h),
              if (_receivers.isEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: WorkspaceTokens.softSlate,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    'No other team members are available to receive a transfer yet.',
                    style: WorkspaceTokens.captionStyle(context: context),
                  ),
                )
              else
                SizedBox(
                  height: 54.h,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _receivers.length,
                    separatorBuilder: (_, _) => SizedBox(width: 8.w),
                    itemBuilder: (_, index) {
                      final member = _receivers[index];
                      final selected = _receiverId == member.userId;
                      return InkWell(
                        onTap: () =>
                            setState(() => _receiverId = member.userId),
                        borderRadius: BorderRadius.circular(13.r),
                        child: AnimatedContainer(
                          duration: WorkspaceTokens.fastDuration,
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.w,
                            vertical: 7.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.lightPurpleColor
                                : AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(13.r),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primaryColor
                                  : AppColors.bordercl,
                              width: selected ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WorkspaceAvatar(
                                name: member.displayName,
                                initials: member.profile?.initials,
                                photoUrl: member.profile?.photoUrl,
                                size: 28.w,
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                member.displayName,
                                style: WorkspaceTokens.captionStyle(
                                  context: context,
                                  color: selected
                                      ? AppColors.primaryColor
                                      : AppColors.textColor,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              SizedBox(height: 14.h),
            ],
            WorkspaceTextField(
              controller: _title,
              label: 'Title',
              hintText: _type == WorkspaceHandoffType.leaveProject
                  ? 'e.g. Stepping back after sprint 2'
                  : 'e.g. Handing over API auth integration',
            ),
            SizedBox(height: 12.h),
            WorkspaceTextField(
              controller: _description,
              label: 'Context & next steps',
              hintText: 'Summarize completed work, open PRs, or blockers',
              maxLines: 4,
              minLines: 3,
            ),
            if (_type == WorkspaceHandoffType.responsibilityTransfer &&
                widget.projectTasks.isNotEmpty) ...[
              SizedBox(height: 14.h),
              Text(
                'Link related tasks (optional)',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.sp,
                ),
              ),
              SizedBox(height: 8.h),
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: widget.projectTasks.take(8).map((task) {
                  final selected = _selectedTaskIds.contains(task.id);
                  return WorkspaceTagPill(
                    label: task.title,
                    color: selected
                        ? AppColors.whiteColor
                        : AppColors.primaryColor,
                    backgroundColor: selected
                        ? AppColors.primaryColor
                        : AppColors.lightPurpleColor,
                    onTap: () => setState(() {
                      if (selected) {
                        _selectedTaskIds.remove(task.id);
                      } else {
                        _selectedTaskIds.add(task.id);
                      }
                    }),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final cubit = context.read<WorkspaceManagementCubit>();
    if (cubit.state.submitting) return;
    if (_title.text.trim().isEmpty || _description.text.trim().isEmpty) {
      setState(
        () => _validationError = 'Please add a title and handoff context.',
      );
      return;
    }

    final receiver = _type == WorkspaceHandoffType.leaveProject
        ? widget.project.createdByUserId
        : _receiverId;
    if (receiver == null || receiver.isEmpty) {
      setState(
        () => _validationError =
            'Select a valid recipient before submitting this handoff.',
      );
      return;
    }

    final relatedIds = _type == WorkspaceHandoffType.leaveProject
        ? _myUnfinishedTasks.map((t) => t.id).toList()
        : _selectedTaskIds.toList();

    await cubit.createHandoff(
      WorkspaceHandoff(
        id: '',
        projectId: widget.project.id,
        initiatorId: widget.userId,
        receiverId: receiver,
        type: _type,
        title: _title.text.trim(),
        description: _description.text.trim(),
        status: WorkspaceHandoffStatus.pending,
        relatedTaskIds: relatedIds,
      ),
    );
    if (!mounted) return;
    if (cubit.state.error != null) {
      final error = cubit.state.error;
      cubit.clearFeedback();
      setState(() => _validationError = error);
      return;
    }
    final message =
        cubit.state.successMessage ?? 'Your handoff is ready for review.';
    cubit.clearFeedback();
    widget.onCompleted(message);
    Navigator.pop(context);
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      onTap: onTap,
      elevated: false,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      color: selected ? AppColors.lightPurpleColor : AppColors.whiteColor,
      borderColor: selected ? AppColors.primaryColor : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 16.sp,
            color: selected ? AppColors.primaryColor : AppColors.greyColor,
          ),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: selected ? AppColors.primaryColor : AppColors.textColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HandoffCard extends StatelessWidget {
  const _HandoffCard({
    required this.handoff,
    required this.members,
    required this.tasks,
    required this.project,
    required this.actorId,
    required this.isLeader,
    required this.submitting,
  });

  final WorkspaceHandoff handoff;
  final List<ProjectMemberProfile> members;
  final List<ProjectTaskModel> tasks;
  final ProjectWorkspaceModel project;
  final String actorId;
  final bool isLeader;
  final bool submitting;

  ProjectMemberProfile? _member(String id) {
    for (final member in members) {
      if (member.userId == id) return member;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final initiator = _member(handoff.initiatorId);
    final receiver = _member(handoff.receiverId);
    final statusColor = HandoffVisuals.statusColor(
      handoff.status,
      context: context,
    );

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

    return WorkspaceSurface(
      onTap: () => HandoffDetailsSheet.show(
        context,
        handoff: handoff,
        project: project,
        members: members,
        tasks: tasks,
        actorId: actorId,
        isLeader: isLeader,
        submitting: submitting,
        onRespond: (status, reason) => _respond(context, status, reason),
        onCompleteLeave: () => _confirmExit(context),
      ),
      padding: EdgeInsets.all(16.w),
      borderColor: handoff.status == WorkspaceHandoffStatus.pending
          ? AppColors.orangeColor.withValues(alpha: 0.28)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    WorkspaceTagPill(
                      label: handoff.type == WorkspaceHandoffType.leaveProject
                          ? 'Leave Project'
                          : 'Transfer',
                      icon: handoff.type == WorkspaceHandoffType.leaveProject
                          ? Icons.exit_to_app_rounded
                          : Icons.swap_horiz_rounded,
                    ),
                    WorkspaceStatusBadge(
                      label: HandoffVisuals.statusLabel(handoff.status),
                      color: statusColor,
                      backgroundColor: HandoffVisuals.statusSoftColor(
                        handoff.status,
                        context: context,
                      ),
                      icon: HandoffVisuals.statusIcon(handoff.status),
                      compact: true,
                    ),
                  ],
                ),
              ),
              if (handoff.createdAt != null) ...[
                SizedBox(width: 8.w),
                Text(
                  WorkspaceTokens.formatRelativeTime(handoff.createdAt!),
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 11.h),
          Text(
            handoff.title.trim().isEmpty
                ? 'Untitled Handoff'
                : handoff.title.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: WorkspaceTokens.cardTitleStyle(
              context: context,
              fontSize: 15.sp,
            ),
          ),
          if (handoff.description.trim().isNotEmpty) ...[
            SizedBox(height: 5.h),
            Text(
              handoff.description.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12.sp,
              ).copyWith(height: 1.4),
            ),
          ],
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                WorkspaceAvatar(
                  name: initiator?.displayName ?? 'Member',
                  initials: initiator?.profile?.initials,
                  photoUrl: initiator?.profile?.photoUrl,
                  size: 24.w,
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    initiator?.displayName ?? 'Project member',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 14.sp,
                    color: AppColors.primaryColor,
                  ),
                ),
                WorkspaceAvatar(
                  name: receiver?.displayName ?? 'Member',
                  initials: receiver?.profile?.initials,
                  photoUrl: receiver?.profile?.photoUrl,
                  size: 24.w,
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    receiver?.displayName ?? 'Project member',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (handoff.relatedTaskIds.isNotEmpty) ...[
            SizedBox(height: 10.h),
            WorkspaceTagPill(
              label:
                  '${handoff.relatedTaskIds.length} linked ${handoff.relatedTaskIds.length == 1 ? 'task' : 'tasks'}',
              icon: Icons.task_alt_outlined,
              color: WorkspaceTokens.slateText,
              backgroundColor: WorkspaceTokens.softSlate,
            ),
          ],
          if (canReceiverRespond || canInitiatorCancel || canCompleteExit) ...[
            SizedBox(height: 12.h),
            Divider(height: 1, color: AppColors.bordercl),
            SizedBox(height: 10.h),
            if (canReceiverRespond)
              Row(
                children: [
                  Expanded(
                    child: WorkspaceDangerButton(
                      label: 'Reject',
                      compact: true,
                      isLoading: submitting,
                      onPressed: () =>
                          _respond(context, WorkspaceHandoffStatus.rejected),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: WorkspacePrimaryButton(
                      label: 'Accept',
                      compact: true,
                      isLoading: submitting,
                      onPressed: () =>
                          _respond(context, WorkspaceHandoffStatus.accepted),
                    ),
                  ),
                ],
              ),
            if (canInitiatorCancel)
              Padding(
                padding: EdgeInsets.only(top: canReceiverRespond ? 8.h : 0),
                child: WorkspaceSecondaryButton(
                  label: 'Cancel Request',
                  compact: true,
                  foregroundColor: AppColors.redColor,
                  isLoading: submitting,
                  onPressed: () =>
                      _respond(context, WorkspaceHandoffStatus.cancelled),
                ),
              ),
            if (canCompleteExit)
              WorkspacePrimaryButton(
                label: 'Complete Member Exit',
                icon: Icons.exit_to_app_rounded,
                compact: true,
                isLoading: submitting,
                onPressed: () => _confirmExit(context),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _respond(
    BuildContext context,
    WorkspaceHandoffStatus status, [
    String? reason,
  ]) async {
    final label = HandoffVisuals.statusLabel(status);
    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: '$label Handoff?',
      message: status == WorkspaceHandoffStatus.accepted
          ? 'Confirm accepting this handoff request.'
          : status == WorkspaceHandoffStatus.rejected
          ? 'The requester will be notified that this handoff was declined.'
          : 'This will withdraw your pending handoff request.',
      confirmLabel: label,
      isDestructive: status != WorkspaceHandoffStatus.accepted,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<WorkspaceManagementCubit>().respondToHandoff(
      projectId: project.id,
      handoffId: handoff.id,
      actorId: actorId,
      status: status,
      reason: reason,
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: 'Complete Member Exit?',
      message: 'All unfinished tasks linked to this leave request must be reassigned first. The member will be removed from the active roster while historical tasks and comments remain preserved.',
      confirmLabel: 'Complete Exit',
      isDestructive: true,
      icon: Icons.exit_to_app_rounded,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<WorkspaceManagementCubit>().completeLeave(
      projectId: project.id,
      handoffId: handoff.id,
      actorId: actorId,
    );
  }
}
