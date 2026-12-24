import 'package:t2mna/core/shared/widgets/copy_link_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_chat/presentation/direct_chat_screen.dart';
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
    this.canRemoveMembers = false,
    this.projectTasks = const [],
  });

  final ProjectMemberProfile member;
  final ProjectWorkspaceModel project;
  final String actorId;
  final bool canManage;
  final bool canRemoveMembers;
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
        if (ModalRoute.of(context)?.isCurrent == false) return;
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
        final canManageLeadership =
            widget.canManage &&
            !isSelf &&
            liveMember.userId != widget.project.createdByUserId;
        final canRemoveMember =
            !isSelf &&
            liveMember.userId != widget.project.createdByUserId &&
            !liveMember.isLeader &&
            !liveMember.isCoLeader &&
            (widget.canManage || widget.canRemoveMembers);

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

        return TeamnaHomeBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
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
              if (!isSelf && liveMember.userId.isNotEmpty) ...[
                SizedBox(height: 12.h),
                WorkspacePrimaryButton(
                  label: 'Message ${liveMember.displayName}',
                  icon: Icons.chat_bubble_outline_rounded,
                  onPressed: () => DirectChatScreen.open(
                    context,
                    peerUid: liveMember.userId,
                    peerName: liveMember.displayName,
                    peerPhotoUrl: profile?.photoUrl,
                  ),
                ),
              ],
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
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Open link',
                        onPressed: () => ExternalLinkService.openWithFeedback(
                          context,
                          profile.githubUrl.trim(),
                        ),
                        icon: Icon(
                          Icons.code_rounded,
                          color: AppColors.primaryColor,
                          size: 22.sp,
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
                      CopyLinkButton(url: profile.githubUrl.trim()),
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
                      Divider(height: 1, color: context.appColors.divider),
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
                                color: context.appColors.success,
                                backgroundColor: context.appColors.success
                                    .withValues(
                                      alpha:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? 0.20
                                          : 0.12,
                                    ),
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
                              color: Theme.of(context).colorScheme.primary,
                              softColor: context.appColors.selectedSurface,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: WorkspaceMetricCard(
                              label: 'Active',
                              value: '$inProgressTasks',
                              icon: Icons.timelapse_rounded,
                              color: context.appColors.warning,
                              softColor: context.appColors.warning.withValues(
                                alpha:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? 0.20
                                    : 0.12,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: WorkspaceMetricCard(
                              label: 'Completed',
                              value: '$completedTasks',
                              icon: Icons.check_circle_outline_rounded,
                              color: context.appColors.success,
                              softColor: context.appColors.success.withValues(
                                alpha:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? 0.20
                                    : 0.12,
                              ),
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
              if (canManageLeadership || canRemoveMember) ...[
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
                      if (canManageLeadership) ...[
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
                        if (canRemoveMember) SizedBox(height: 10.h),
                      ],
                      if (canRemoveMember)
                        WorkspaceDangerButton(
                          label: 'Remove from Project',
                          icon: Icons.person_remove_outlined,
                          isLoading: state.submitting,
                          onPressed: state.submitting
                              ? null
                              : () => _confirmRemove(context, liveMember),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        );
      },
    );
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
        WorkspacePermission.manageRoles => 'Manage roles',
        WorkspacePermission.manageRecruitment => 'Manage recruitment',
        WorkspacePermission.inviteMembers => 'Invite members',
        WorkspacePermission.editProject => 'Edit project',
        WorkspacePermission.createMeetings => 'Create meetings',
        WorkspacePermission.manageMeetings => 'Manage meetings',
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
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [AppColors.primaryColor, Color(0xFF4F34A6)],
        ),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.22),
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
          Icon(icon, size: 17.sp, color: Theme.of(context).colorScheme.primary),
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

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _t(String en, String ar) => _isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WorkspaceManagementCubit>().state;
    final submitting = state.submitting;
    return PopScope(
      canPop: !submitting,
      child: WorkspaceBottomSheet(
        title: _t('Co-leader Access', 'صلاحيات القائد المشارك'),
        subtitle: _isArabic
            ? 'حدد صلاحيات ${widget.member.displayName}'
            : 'Configure permissions for ${widget.member.displayName}',
        footer: Row(
          children: [
            Expanded(
              child: WorkspaceSecondaryButton(
                label: _t('Cancel', 'إلغاء'),
                compact: true,
                onPressed: submitting ? null : () => Navigator.pop(context),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: WorkspacePrimaryButton(
                label: _t('Save Access', 'حفظ الصلاحيات'),
                compact: true,
                isLoading: submitting,
                onPressed: () async {
                  final cubit = context.read<WorkspaceManagementCubit>();
                  await cubit.updateMemberLeadership(
                    projectId: widget.project.id,
                    actorId: widget.actorId,
                    memberId: widget.member.userId,
                    leadershipRole: _isCoLeader
                        ? WorkspaceLeadershipRole.coLeader
                        : WorkspaceLeadershipRole.member,
                    permissions: _isCoLeader ? _permissions : {},
                  );
                  if (context.mounted && cubit.state.error == null) {
                    Navigator.pop(context);
                  }
                },
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.error != null) ...[
              WorkspaceSurface(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Text(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              SizedBox(height: 10.h),
            ],
            WorkspaceSurface(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('Co-leader role', 'دور القائد المشارك'),
                          style: WorkspaceTokens.cardTitleStyle(
                            context: context,
                            fontSize: 14.sp,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          _t(
                            'Delegate selected leadership controls in this project.',
                            'فوّض صلاحيات الإدارة المحددة في هذا المشروع.',
                          ),
                          style: WorkspaceTokens.captionStyle(context: context),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _isCoLeader,
                    activeTrackColor: AppColors.primaryColor,
                    onChanged: submitting
                        ? null
                        : (value) => setState(() => _isCoLeader = value),
                  ),
                ],
              ),
            ),
            if (_isCoLeader) ...[
              SizedBox(height: 16.h),
              WorkspaceSectionHeader(
                title: _t('Workspace permissions', 'صلاحيات مساحة العمل'),
                subtitle: _t(
                  'Permissions apply only inside this workspace',
                  'تُطبق الصلاحيات داخل مساحة العمل هذه فقط',
                ),
              ),
              SizedBox(height: 10.h),
              ...WorkspacePermission.values.map((permission) {
                final enabled = _permissions[permission.name] ?? false;
                final semantic = context.appColors;
                final colors = Theme.of(context).colorScheme;
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: WorkspaceSurface(
                    onTap: submitting
                        ? null
                        : () => setState(
                            () => _permissions[permission.name] = !enabled,
                          ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 11.h,
                    ),
                    borderColor: enabled
                        ? colors.primary.withValues(alpha: 0.45)
                        : semantic.border,
                    color: enabled
                        ? colors.primary.withValues(
                            alpha: isDark ? 0.20 : 0.09,
                          )
                        : semantic.card,
                    child: Row(
                      children: [
                        Icon(
                          enabled
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          color: enabled
                              ? colors.primary
                              : semantic.textSecondary,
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
      ),
    );
  }

  String _title(WorkspacePermission permission) => switch (permission) {
    WorkspacePermission.manageApplications => _t(
      'Review applications',
      'مراجعة الطلبات',
    ),
    WorkspacePermission.createTasks => _t('Create tasks', 'إنشاء المهام'),
    WorkspacePermission.assignTasks => _t('Assign tasks', 'تعيين المهام'),
    WorkspacePermission.manageTasks => _t('Manage tasks', 'إدارة المهام'),
    WorkspacePermission.manageMembers => _t('Manage members', 'إدارة الأعضاء'),
    WorkspacePermission.manageRoles => _t('Manage roles', 'إدارة الأدوار'),
    WorkspacePermission.manageRecruitment => _t(
      'Manage recruitment',
      'إدارة التوظيف',
    ),
    WorkspacePermission.inviteMembers => _t('Invite members', 'دعوة الأعضاء'),
    WorkspacePermission.editProject => _t('Edit project', 'تعديل المشروع'),
    WorkspacePermission.createMeetings => _t(
      'Create meetings',
      'إنشاء الاجتماعات',
    ),
    WorkspacePermission.manageMeetings => _t(
      'Manage meetings',
      'إدارة الاجتماعات',
    ),
  };

  String _description(WorkspacePermission permission) => switch (permission) {
    WorkspacePermission.manageApplications => _t(
      'Review, accept, or reject project applicants.',
      'راجع طلبات الانضمام إلى المشروع واقبلها أو ارفضها.',
    ),
    WorkspacePermission.createTasks => _t(
      'Create new tasks and subtasks on the board.',
      'أنشئ مهاماً ومهاماً فرعية في لوحة العمل.',
    ),
    WorkspacePermission.assignTasks => _t(
      'Assign and reassign tasks across team members.',
      'عيّن المهام وأعد توزيعها بين أعضاء الفريق.',
    ),
    WorkspacePermission.manageTasks => _t(
      'Edit, update status, and archive project tasks.',
      'عدّل مهام المشروع وحدّث حالتها أو أرشفها.',
    ),
    WorkspacePermission.manageMembers => _t(
      'Remove regular members. Only the primary leader can manage co-leaders.',
      'أزل الأعضاء. القائد الأساسي وحده يدير القادة المشاركين.',
    ),
    WorkspacePermission.manageRoles => _t(
      'Create, edit, and safely remove project roles.',
      'أنشئ أدوار المشروع وعدّلها أو أزلها بأمان.',
    ),
    WorkspacePermission.manageRecruitment => _t(
      'Change recruitment status and application dates.',
      'غيّر حالة التوظيف ومواعيد التقديم.',
    ),
    WorkspacePermission.inviteMembers => _t(
      'Create and revoke project invitations.',
      'أنشئ دعوات المشروع وألغها.',
    ),
    WorkspacePermission.editProject => _t(
      'Edit project details and workspace settings.',
      'عدّل تفاصيل المشروع وإعدادات مساحة العمل.',
    ),
    WorkspacePermission.createMeetings => _t(
      'Schedule project meetings with your connected Google Calendar.',
      'جدول اجتماعات المشروع باستخدام تقويم Google المتصل.',
    ),
    WorkspacePermission.manageMeetings => _t(
      'Manage meeting status and schedules. Calendar changes use the organizer’s connected account.',
      'أدر حالة الاجتماعات ومواعيدها. تُجرى تغييرات التقويم بحساب المنظم المتصل.',
    ),
  };
}
