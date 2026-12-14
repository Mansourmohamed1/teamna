import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class MemberDetailsScreen extends StatefulWidget {
  const MemberDetailsScreen({
    super.key,
    required this.member,
    required this.project,
    required this.actorId,
    required this.canManage,
    this.projectTasks = const [],
  });

  final ProjectMemberProfile member;
  final ProjectWorkspaceModel project;
  final String actorId;
  final bool canManage;
  final List<ProjectTaskModel> projectTasks;

  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
      listenWhen: (prev, curr) =>
          prev.error != curr.error ||
          prev.successMessage != curr.successMessage,
      listener: (context, state) {
        final msg = state.error ?? state.successMessage;
        if (msg != null) {
          AppToast.showToast(
            context: context,
            title: state.error != null ? 'Action failed' : 'Member updated',
            description: msg,
            type: state.error != null
                ? ToastificationType.error
                : ToastificationType.success,
          );
          context.read<WorkspaceManagementCubit>().clearFeedback();
          if (state.successMessage == 'Member removed from project.' &&
              context.mounted) {
            Navigator.pop(context);
          }
        }
      },
      builder: (context, state) {
        final liveMember = state.members.firstWhere(
          (m) => m.userId == widget.member.userId,
          orElse: () => widget.member,
        );
        final profile = liveMember.profile;
        final isSelf = liveMember.userId == widget.actorId;
        final canManageMember = widget.canManage && !isSelf;

        final assignedTasks = widget.projectTasks
            .where((t) => t.assigneeId == liveMember.userId)
            .toList();
        final completedTasks = assignedTasks
            .where((t) => t.status == ProjectTaskStatus.done)
            .length;
        final inProgressTasks = assignedTasks
            .where(
              (t) =>
                  t.status == ProjectTaskStatus.inProgress ||
                  t.status == ProjectTaskStatus.inReview,
            )
            .length;

        final activePermissions = WorkspacePermission.values
            .where((p) => liveMember.permissions[p.name] == true)
            .toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
              'Member Profile',
              style: WorkspaceTokens.headingStyle(
                context: context,
                fontSize: 18.sp,
              ),
            ),
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              AppDesign.padding,
              8.h,
              AppDesign.padding,
              32.h,
            ),
            children: [
              _ProfileHeroCard(
                member: liveMember,
                isPrimaryLeader:
                    widget.project.createdByUserId == liveMember.userId,
                isSelf: isSelf,
              ),
              SizedBox(height: 16.h),
              if (profile != null && profile.bio.trim().isNotEmpty) ...[
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(title: 'About'),
                      SizedBox(height: 8.h),
                      Text(
                        profile.bio.trim(),
                        style: WorkspaceTokens.bodyStyle(
                          context: context,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
              ],
              if (profile != null && profile.skills.isNotEmpty) ...[
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WorkspaceSectionHeader(
                        title: 'Skills & Technologies',
                        count: profile.skills.length,
                      ),
                      SizedBox(height: 10.h),
                      Wrap(
                        spacing: 7.w,
                        runSpacing: 7.h,
                        children: profile.skills
                            .map((skill) => WorkspaceTagPill(label: skill))
                            .toList(),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
              ],
              if (profile != null && profile.githubUrl.trim().isNotEmpty) ...[
                WorkspaceSurface(
                  onTap: () => _copyLink(context, profile.githubUrl.trim()),
                  child: Row(
                    children: [
                      Container(
                        width: 40.w,
                        height: 40.w,
                        decoration: BoxDecoration(
                          color: AppColors.lightPurpleColor,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.code_rounded,
                          color: AppColors.primaryColor,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GitHub / Portfolio',
                              style: WorkspaceTokens.cardTitleStyle(
                                context: context,
                                fontSize: 13.5.sp,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              profile.githubUrl.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                color: AppColors.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.copy_rounded,
                        size: 18.sp,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
              ],
              WorkspaceSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WorkspaceSectionHeader(title: 'Project Membership'),
                    SizedBox(height: 12.h),
                    _MembershipRow(
                      icon: Icons.badge_outlined,
                      label: 'Project role',
                      value: liveMember.membership.role.trim().isEmpty
                          ? 'Member'
                          : WorkspaceTokens.formatLabel(
                              liveMember.membership.role,
                            ),
                    ),
                    _MembershipRow(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Access tier',
                      value: widget.project.createdByUserId == liveMember.userId
                          ? 'Primary Leader'
                          : liveMember.isCoLeader
                          ? 'Co-leader'
                          : 'Team Member',
                    ),
                    if (liveMember.membership.joinedAt != null)
                      _MembershipRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Joined project',
                        value: WorkspaceTokens.formatShortDate(
                          liveMember.membership.joinedAt!,
                        ),
                      ),
                    if (liveMember.isCoLeader &&
                        activePermissions.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Divider(height: 1, color: AppColors.bordercl),
                      SizedBox(height: 10.h),
                      Text(
                        'Granted co-leader permissions',
                        style: WorkspaceTokens.captionStyle(
                          context: context,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 6.h,
                        children: activePermissions
                            .map(
                              (p) => WorkspaceTagPill(
                                label: _permissionLabel(p),
                                color: AppColors.greenColor,
                                backgroundColor: AppColors.lightGreenColor,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.projectTasks.isNotEmpty) ...[
                SizedBox(height: 14.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(
                        title: 'Project Contribution',
                        subtitle: 'Calculated from active project tasks',
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Expanded(
                            child: WorkspaceMetricCard(
                              label: 'Assigned',
                              value: '${assignedTasks.length}',
                              icon: Icons.assignment_outlined,
                              color: AppColors.primaryColor,
                              softColor: AppColors.lightPurpleColor,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: WorkspaceMetricCard(
                              label: 'Active',
                              value: '$inProgressTasks',
                              icon: Icons.timelapse_rounded,
                              color: AppColors.orangeColor,
                              softColor: WorkspaceTokens.softOrange,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: WorkspaceMetricCard(
                              label: 'Completed',
                              value: '$completedTasks',
                              icon: Icons.check_circle_outline_rounded,
                              color: AppColors.greenColor,
                              softColor: AppColors.lightGreenColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (profile == null) ...[
                SizedBox(height: 14.h),
                const WorkspaceEmptyState(
                  icon: Icons.person_search_outlined,
                  title: 'Extended Profile Unavailable',
                  subtitle: 'This member has not completed additional profile details yet.',
                ),
              ],
              if (canManageMember) ...[
                SizedBox(height: 20.h),
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(
                        title: 'Leader Controls',
                        subtitle: 'Manage project-specific role and access',
                      ),
                      SizedBox(height: 12.h),
                      WorkspaceSecondaryButton(
                        label: liveMember.isCoLeader
                            ? 'Manage Co-leader Access'
                            : 'Promote to Co-leader',
                        icon: Icons.admin_panel_settings_outlined,
                        tinted: true,
                        onPressed: state.submitting
                            ? null
                            : () => _showAccessSheet(context, liveMember),
                      ),
                      SizedBox(height: 10.h),
                      WorkspaceDangerButton(
                        label: 'Remove from Project',
                        icon: Icons.person_remove_outlined,
                        isLoading: state.submitting,
                        onPressed: () => _confirmRemove(context, liveMember),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _copyLink(BuildContext context, String url) {
    ExternalLinkService.openWithFeedback(context, url);
  }

  void _showAccessSheet(BuildContext context, ProjectMemberProfile member) {
    final cubit = context.read<WorkspaceManagementCubit>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: CoLeaderAccessSheet(
          member: member,
          project: widget.project,
          actorId: widget.actorId,
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    ProjectMemberProfile member,
  ) async {
    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: 'Remove ${member.displayName}?',
      message: 'They will immediately lose access to this project workspace. Historical tasks and comments are preserved.',
      confirmLabel: 'Remove Member',
      isDestructive: true,
      icon: Icons.person_remove_outlined,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<WorkspaceManagementCubit>().removeMember(
      projectId: widget.project.id,
      actorId: widget.actorId,
      memberId: member.userId,
    );
  }

  String _permissionLabel(WorkspacePermission permission) =>
      switch (permission) {
        WorkspacePermission.manageApplications => 'Manage applications',
        WorkspacePermission.createTasks => 'Create tasks',
        WorkspacePermission.assignTasks => 'Assign tasks',
        WorkspacePermission.manageTasks => 'Manage tasks',
        WorkspacePermission.manageMembers => 'Manage members',
        WorkspacePermission.editProject => 'Edit project',
      };
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.member,
    required this.isPrimaryLeader,
    required this.isSelf,
  });

  final ProjectMemberProfile member;
  final bool isPrimaryLeader;
  final bool isSelf;

  @override
  Widget build(BuildContext context) {
    final profile = member.profile;
    final tags = [
      if ((profile?.trackTag ?? '').trim().isNotEmpty) profile!.trackTag.trim(),
      if ((profile?.batchTag ?? '').trim().isNotEmpty) profile!.batchTag.trim(),
      if ((profile?.level ?? '').trim().isNotEmpty) profile!.level.trim(),
    ];

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WorkspaceAvatar(
                name: member.displayName,
                initials: profile?.initials,
                photoUrl: profile?.photoUrl,
                size: 68.w,
                isVerified: profile?.isVerified == true,
                backgroundColor: AppColors.whiteColor.withValues(alpha: 0.18),
                foregroundColor: AppColors.whiteColor,
                borderColor: AppColors.whiteColor.withValues(alpha: 0.35),
                borderWidth: 2,
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: WorkspaceTokens.headingStyle(
                              context: context,
                              color: AppColors.whiteColor,
                              fontSize: 19.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      member.subtitle.isEmpty
                          ? 'Project member'
                          : member.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        color: AppColors.whiteColor.withValues(alpha: 0.85),
                        fontSize: 12.5.sp,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: [
                        WorkspaceStatusBadge(
                          label: isPrimaryLeader
                              ? 'Primary Leader'
                              : member.isLeader
                              ? 'Leader'
                              : member.isCoLeader
                              ? 'Co-leader'
                              : WorkspaceTokens.formatLabel(
                                  member.membership.role,
                                ),
                          color: AppColors.whiteColor,
                          backgroundColor: isPrimaryLeader || member.isLeader
                              ? AppColors.orangeColor
                              : AppColors.whiteColor.withValues(alpha: 0.2),
                          icon: isPrimaryLeader || member.isLeader
                              ? Icons.workspace_premium_rounded
                              : Icons.person_outline_rounded,
                          compact: true,
                        ),
                        if (isSelf)
                          WorkspaceStatusBadge(
                            label: 'You',
                            color: AppColors.whiteColor,
                            backgroundColor: AppColors.greenColor,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tags.isNotEmpty) ...[
            SizedBox(height: 14.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: tags
                  .map(
                    (tag) => WorkspaceTagPill(
                      label: tag,
                      color: AppColors.whiteColor,
                      backgroundColor: AppColors.whiteColor.withValues(
                        alpha: 0.16,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _MembershipRow extends StatelessWidget {
  const _MembershipRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        children: [
          Icon(icon, size: 17.sp, color: AppColors.primaryColor),
          SizedBox(width: 9.w),
          Expanded(
            child: Text(
              label,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.5.sp,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.5.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CoLeaderAccessSheet extends StatefulWidget {
  const CoLeaderAccessSheet({
    super.key,
    required this.member,
    required this.project,
    required this.actorId,
  });

  final ProjectMemberProfile member;
  final ProjectWorkspaceModel project;
  final String actorId;

  @override
  State<CoLeaderAccessSheet> createState() => _CoLeaderAccessSheetState();
}

class _CoLeaderAccessSheetState extends State<CoLeaderAccessSheet> {
  late bool _isCoLeader = widget.member.isCoLeader;
  late final Map<String, bool> _permissions = Map<String, bool>.from(
    widget.member.permissions,
  );

  @override
  Widget build(BuildContext context) {
    final submitting = context
        .watch<WorkspaceManagementCubit>()
        .state
        .submitting;
    return WorkspaceBottomSheet(
      title: 'Co-leader Access',
      subtitle: 'Configure permissions for ${widget.member.displayName}',
      footer: Row(
        children: [
          Expanded(
            child: WorkspaceSecondaryButton(
              label: 'Cancel',
              compact: true,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: WorkspacePrimaryButton(
              label: 'Save Access',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                await context
                    .read<WorkspaceManagementCubit>()
                    .updateMemberLeadership(
                      projectId: widget.project.id,
                      actorId: widget.actorId,
                      memberId: widget.member.userId,
                      leadershipRole: _isCoLeader
                          ? WorkspaceLeadershipRole.coLeader
                          : WorkspaceLeadershipRole.member,
                      permissions: _isCoLeader ? _permissions : {},
                    );
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceSurface(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Co-leader role',
                        style: WorkspaceTokens.cardTitleStyle(
                          context: context,
                          fontSize: 14.sp,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Delegate selected leadership controls in this project.',
                        style: WorkspaceTokens.captionStyle(context: context),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _isCoLeader,
                  activeTrackColor: AppColors.primaryColor,
                  onChanged: (value) => setState(() => _isCoLeader = value),
                ),
              ],
            ),
          ),
          if (_isCoLeader) ...[
            SizedBox(height: 16.h),
            const WorkspaceSectionHeader(
              title: 'Granular Permissions',
              subtitle: 'Permissions apply only inside this workspace',
            ),
            SizedBox(height: 10.h),
            ...WorkspacePermission.values.map((permission) {
              final enabled = _permissions[permission.name] ?? false;
              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: WorkspaceSurface(
                  onTap: () =>
                      setState(() => _permissions[permission.name] = !enabled),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 11.h,
                  ),
                  borderColor: enabled
                      ? AppColors.primaryColor.withValues(alpha: 0.35)
                      : null,
                  color: enabled
                      ? AppColors.lightPurpleColor.withValues(alpha: 0.45)
                      : AppColors.whiteColor,
                  child: Row(
                    children: [
                      Icon(
                        enabled
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: enabled
                            ? AppColors.primaryColor
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 20.sp,
                      ),
                      SizedBox(width: 11.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _title(permission),
                              style: WorkspaceTokens.cardTitleStyle(
                                context: context,
                                fontSize: 13.5.sp,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              _description(permission),
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 11.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _title(WorkspacePermission permission) => switch (permission) {
    WorkspacePermission.manageApplications => 'Manage Applications',
    WorkspacePermission.createTasks => 'Create Tasks',
    WorkspacePermission.assignTasks => 'Assign Tasks',
    WorkspacePermission.manageTasks => 'Manage Tasks',
    WorkspacePermission.manageMembers => 'Manage Members',
    WorkspacePermission.editProject => 'Edit Project',
  };

  String _description(WorkspacePermission permission) => switch (permission) {
    WorkspacePermission.manageApplications =>
      'Review, accept, or reject project applicants.',
    WorkspacePermission.createTasks =>
      'Create new tasks and subtasks on the board.',
    WorkspacePermission.assignTasks =>
      'Assign and reassign tasks across team members.',
    WorkspacePermission.manageTasks =>
      'Edit, update status, and archive project tasks.',
    WorkspacePermission.manageMembers => 'View member management details (promoting or removing members remains primary-leader only).',
    WorkspacePermission.editProject =>
      'Edit project details and workspace settings.',
  };
}
