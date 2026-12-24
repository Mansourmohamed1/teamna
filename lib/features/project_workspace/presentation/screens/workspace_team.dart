import 'dart:convert';
import 'dart:math';

import 'package:t2mna/core/shared/widgets/form_controllers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/domain/workspace_permission_policy.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/member_details_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class WorkspaceTeam extends StatefulWidget {
  const WorkspaceTeam({
    super.key,
    required this.project,
    this.showManagementActions = true,
    this.currentUserId,
    this.projectTasks = const [],
  });

  final ProjectWorkspaceModel project;
  final bool showManagementActions;
  final String? currentUserId;
  final List<ProjectTaskModel> projectTasks;

  @override
  State<WorkspaceTeam> createState() => _WorkspaceTeamState();
}

class _WorkspaceTeamState extends State<WorkspaceTeam> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _role;

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
      listenWhen: (oldState, newState) =>
          oldState.error != newState.error ||
          oldState.successMessage != newState.successMessage,
      listener: _feedback,
      builder: (context, state) {
        final actorMember = WorkspacePermissionPolicy.resolveMember(
          widget.project,
          state.members,
          _userId,
        );
        final canManageLeadership =
            widget.showManagementActions &&
            WorkspacePermissionPolicy.canManageLeadership(
              widget.project,
              _userId,
            );
        final canManageMembers =
            widget.showManagementActions &&
            WorkspacePermissionPolicy.canManageMembers(
              widget.project,
              actorMember,
              _userId,
            );
        final canInvite =
            widget.showManagementActions &&
            WorkspacePermissionPolicy.canInviteMembers(
              widget.project,
              actorMember,
              _userId,
            );
        final sortedMembers = [...state.members]
          ..sort((a, b) {
            final aRank =
                a.userId == widget.project.createdByUserId || a.isLeader
                ? 0
                : a.isCoLeader
                ? 1
                : 2;
            final bRank =
                b.userId == widget.project.createdByUserId || b.isLeader
                ? 0
                : b.isCoLeader
                ? 1
                : 2;
            if (aRank != bRank) return aRank.compareTo(bRank);
            return a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            );
          });

        final roles =
            sortedMembers
                .map((m) => m.membership.role.trim())
                .where((r) => r.isNotEmpty)
                .toSet()
                .toList()
              ..sort();

        final q = _query.trim().toLowerCase();
        final filteredMembers = sortedMembers.where((member) {
          if (_role != null && member.membership.role.trim() != _role) {
            return false;
          }
          if (q.isEmpty) return true;
          final haystack = [
            member.displayName,
            member.subtitle,
            member.membership.role,
            ...(member.profile?.skills ?? const <String>[]),
          ].join(' ').toLowerCase();
          return haystack.contains(q);
        }).toList();

        final leadersCount = sortedMembers
            .where((m) => m.isLeader || m.isCoLeader)
            .length;
        final subtitle = sortedMembers.isEmpty
            ? 'Loading team roster'
            : '$leadersCount leadership · ${sortedMembers.length - leadersCount} contributors';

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
                    title: 'Team',
                    subtitle: subtitle,
                    count: sortedMembers.length,
                    trailing: canInvite
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(12.r),
                                onTap: () => _showInviteDialog(context),
                                child: WorkspaceStatusBadge(
                                  label: 'Invite',
                                  color: Theme.of(context).colorScheme.primary,
                                  backgroundColor:
                                      context.appColors.selectedSurface,
                                  icon: Icons.person_add_alt_1_outlined,
                                  compact: true,
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                  SizedBox(height: 12.h),
                  WorkspaceSearchField(
                    controller: _searchController,
                    query: _query,
                    hintText: 'Search members by name, role, or skill...',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  if (roles.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    WorkspaceFilterPillBar<String?>(
                      selectedValue: _role,
                      onSelected: (value) => setState(() => _role = value),
                      items: [
                        WorkspaceFilterItem<String?>(
                          value: null,
                          label: 'All',
                          count: sortedMembers.length,
                        ),
                        ...roles.map(
                          (role) => WorkspaceFilterItem<String?>(
                            value: role,
                            label: WorkspaceTokens.formatLabel(role),
                            count: sortedMembers
                                .where((m) => m.membership.role.trim() == role)
                                .length,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _body(
                context,
                state,
                filteredMembers,
                canManageLeadership: canManageLeadership,
                canManageMembers: canManageMembers,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    WorkspaceManagementState state,
    List<ProjectMemberProfile> members, {
    required bool canManageLeadership,
    required bool canManageMembers,
  }) {
    if (state.loading && state.members.isEmpty) {
      return WorkspaceLoadingSkeleton(
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          4.h,
          AppDesign.padding,
          96.h,
        ),
      );
    }

    if (state.error != null && state.members.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(AppDesign.padding),
        child: WorkspaceErrorState(
          title: 'Could Not Load Team',
          message: state.error!,
          onRetry: () => context
              .read<WorkspaceManagementCubit>()
              .watchWorkspace(widget.project.id),
        ),
      );
    }

    if (members.isEmpty) {
      final hasFilter = _query.trim().isNotEmpty || _role != null;
      return ListView(
        padding: EdgeInsets.all(AppDesign.padding),
        children: [
          SizedBox(height: 20.h),
          WorkspaceEmptyState(
            icon: Icons.groups_outlined,
            title: hasFilter ? 'No Matching Members' : 'No Team Members Yet',
            subtitle: hasFilter
                ? 'Try clearing your search or role filter.'
                : 'Accepted applicants and collaborators will appear here.',
            actionLabel: hasFilter ? 'Clear Filters' : null,
            onAction: hasFilter
                ? () {
                    _searchController.clear();
                    setState(() {
                      _query = '';
                      _role = null;
                    });
                  }
                : null,
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        4.h,
        AppDesign.padding,
        96.h,
      ),
      itemCount: members.length,
      separatorBuilder: (_, _) => SizedBox(height: 10.h),
      itemBuilder: (context, index) {
        final member = members[index];
        final isSelf = member.userId == _userId;
        final canManageMember =
            canManageLeadership &&
            !isSelf &&
            member.userId != widget.project.createdByUserId;
        final canRemoveMember =
            canManageMembers &&
            WorkspacePermissionPolicy.canRemoveMember(
              project: widget.project,
              actorMember: WorkspacePermissionPolicy.resolveMember(
                widget.project,
                state.members,
                _userId,
              ),
              targetMember: member,
              userId: _userId,
            );
        return WorkspaceMemberCard(
          member: member,
          isCurrentUser: isSelf,
          onTap: () => _openDetails(
            context,
            member,
            canManageLeadership: canManageLeadership,
            canManageMembers: canManageMembers,
          ),
          trailing: canManageMember || canRemoveMember
              ? PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 20.sp,
                    color: context.appColors.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  onSelected: (action) {
                    if (action == 'profile') {
                      _openDetails(
                        context,
                        member,
                        canManageLeadership: canManageLeadership,
                        canManageMembers: canManageMembers,
                      );
                    } else if (action == 'access' && canManageMember) {
                      _showAccess(context, member);
                    } else if (action == 'remove' && canRemoveMember) {
                      _confirmRemove(context, member);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'profile',
                      child: Text('View profile'),
                    ),
                    if (canManageMember)
                      const PopupMenuItem(
                        value: 'access',
                        child: Text('Co-leader access'),
                      ),
                    if (canRemoveMember)
                      const PopupMenuItem(
                        value: 'remove',
                        child: Text('Remove from project'),
                      ),
                  ],
                )
              : null,
        );
      },
    );
  }

  void _openDetails(
    BuildContext context,
    ProjectMemberProfile member, {
    required bool canManageLeadership,
    required bool canManageMembers,
  }) {
    final cubit = context.read<WorkspaceManagementCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: MemberDetailsScreen(
            member: member,
            project: widget.project,
            actorId: _userId,
            canManage: canManageLeadership,
            canRemoveMembers: canManageMembers,
            projectTasks: widget.projectTasks,
          ),
        ),
      ),
    );
  }

  void _showAccess(BuildContext context, ProjectMemberProfile member) {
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
          actorId: _userId,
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
      message:
          '${member.displayName} will no longer have access to this workspace. Historical tasks and comments are preserved.',
      confirmLabel: 'Remove',
      isDestructive: true,
      icon: Icons.person_remove_outlined,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<WorkspaceManagementCubit>().removeMember(
      projectId: widget.project.id,
      actorId: _userId,
      memberId: member.userId,
    );
  }

  Future<void> _showInviteDialog(BuildContext context) async {
    final cubit = context.read<WorkspaceManagementCubit>();
    String? inviteUrl;
    String? errorMsg;
    String? idempotencyKey;
    bool generating = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => FormControllers(
        initialValues: ['Member'],
        builder: (context, controllers) {
          final roleController = controllers[0];
          return StatefulBuilder(
            builder: (ctx, setDialogState) {
              final semantic = ctx.appColors;
              final colors = Theme.of(ctx).colorScheme;
              final isDark = Theme.of(ctx).brightness == Brightness.dark;
              return PopScope(
                canPop: !generating,
                child: Dialog(
                  backgroundColor: semantic.elevatedSurface,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24.r),
                    side: BorderSide(color: semantic.border),
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(22.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42.w,
                              height: 42.w,
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(
                                  alpha: isDark ? 0.22 : 0.12,
                                ),
                                borderRadius: BorderRadius.circular(13.r),
                              ),
                              child: Icon(
                                Icons.person_add_alt_1_outlined,
                                color: colors.primary,
                                size: 20.sp,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Invite Member',
                                    style: WorkspaceTokens.headingStyle(
                                      context: ctx,
                                      fontSize: 16.5.sp,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'Create a shareable workspace invite link.',
                                    style: WorkspaceTokens.captionStyle(
                                      context: ctx,
                                      fontSize: 11.5.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16.h),
                        TextField(
                          controller: roleController,
                          // Once the link has been created its role metadata is
                          // part of the persisted invitation. Keep the form
                          // stable so the displayed selection cannot diverge
                          // from the generated URL.
                          enabled: !generating && inviteUrl == null,
                          onChanged: (_) => idempotencyKey = null,
                          decoration: const InputDecoration(
                            labelText: 'Role title',
                            hintText: 'e.g. Flutter Developer',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        if (errorMsg != null) ...[
                          SizedBox(height: 10.h),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 9.h,
                            ),
                            decoration: BoxDecoration(
                              color: semantic.error.withValues(
                                alpha: isDark ? 0.20 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: semantic.error.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Text(
                              errorMsg!,
                              style: WorkspaceTokens.captionStyle(
                                context: ctx,
                                color: semantic.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (inviteUrl != null) ...[
                          SizedBox(height: 14.h),
                          Container(
                            padding: EdgeInsets.all(12.w),
                            decoration: BoxDecoration(
                              color: semantic.card,
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(color: semantic.border),
                            ),
                            child: SelectableText(
                              inviteUrl!,
                              style: WorkspaceTokens.captionStyle(
                                context: ctx,
                                color: semantic.textPrimary,
                                fontSize: 11.5.sp,
                              ),
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Wrap(
                            spacing: 8.w,
                            runSpacing: 8.h,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.copy_outlined, size: 16),
                                label: const Text('Copy Link'),
                                onPressed: () async {
                                  try {
                                    await Clipboard.setData(
                                      ClipboardData(text: inviteUrl!.trim()),
                                    );
                                    if (!ctx.mounted) return;
                                    AppToast.showToast(
                                      context: ctx,
                                      title: 'Copied',
                                      description:
                                          'Invitation link copied to clipboard.',
                                      type: ToastificationType.success,
                                    );
                                  } catch (_) {
                                    if (!ctx.mounted) return;
                                    AppToast.showToast(
                                      context: ctx,
                                      title: 'Could not copy link',
                                      description: 'Please try again.',
                                      type: ToastificationType.error,
                                    );
                                  }
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.ios_share_outlined,
                                  size: 16,
                                ),
                                label: const Text('Share'),
                                onPressed: () async {
                                  final box =
                                      ctx.findRenderObject() as RenderBox?;
                                  final origin = box == null
                                      ? null
                                      : box.localToGlobal(Offset.zero) &
                                            box.size;
                                  try {
                                    await SharePlus.instance.share(
                                      ShareParams(
                                        text:
                                            'Join "${widget.project.projectName}" on T2MNA: ${inviteUrl!}',
                                        sharePositionOrigin: origin,
                                      ),
                                    );
                                  } catch (_) {
                                    if (!ctx.mounted) return;
                                    AppToast.showToast(
                                      context: ctx,
                                      title: 'Could not share invitation',
                                      description: 'Please try again.',
                                      type: ToastificationType.error,
                                    );
                                  }
                                },
                              ),
                              ElevatedButton.icon(
                                icon: const Icon(
                                  Icons.share_outlined,
                                  size: 16,
                                ),
                                label: const Text('WhatsApp'),
                                onPressed: () {
                                  final text =
                                      'Join "${widget.project.projectName}" on T2MNA: $inviteUrl';
                                  ExternalLinkService.openWithFeedback(
                                    ctx,
                                    'https://wa.me/?text=${Uri.encodeComponent(text)}',
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                        SizedBox(height: 18.h),
                        Row(
                          children: [
                            Expanded(
                              child: WorkspaceSecondaryButton(
                                label: 'Close',
                                compact: true,
                                onPressed: generating
                                    ? null
                                    : () => Navigator.of(dialogContext).pop(),
                              ),
                            ),
                            if (inviteUrl == null) ...[
                              SizedBox(width: 10.w),
                              Expanded(
                                child: WorkspacePrimaryButton(
                                  label: generating
                                      ? 'Generating...'
                                      : 'Generate Link',
                                  compact: true,
                                  isLoading: generating,
                                  onPressed: generating
                                      ? null
                                      : () async {
                                          final requestKey = idempotencyKey ??=
                                              base64UrlEncode(
                                                List<int>.generate(
                                                  24,
                                                  (_) =>
                                                      Random.secure().nextInt(
                                                        256,
                                                      ),
                                                ),
                                              ).replaceAll('=', '');
                                          setDialogState(() {
                                            generating = true;
                                            errorMsg = null;
                                          });
                                          try {
                                            final url = await cubit
                                                .createProjectInvitation(
                                                  projectId: widget.project.id,
                                                  actorId: _userId,
                                                  roleTitle:
                                                      roleController.text
                                                          .trim()
                                                          .isEmpty
                                                      ? 'Member'
                                                      : roleController.text
                                                            .trim(),
                                                  idempotencyKey: requestKey,
                                                );
                                            if (!context.mounted) return;
                                            setDialogState(() {
                                              inviteUrl = url;
                                              generating = false;
                                            });
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            final message = e
                                                .toString()
                                                .replaceFirst(
                                                  'Exception: ',
                                                  '',
                                                );
                                            setDialogState(() {
                                              errorMsg = message;
                                              if (message.contains(
                                                'expired or is no longer active',
                                              )) {
                                                idempotencyKey = null;
                                              }
                                              generating = false;
                                            });
                                          }
                                        },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _feedback(BuildContext context, WorkspaceManagementState state) {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final message = state.error ?? state.successMessage;
    if (message != null) {
      AppToast.showToast(
        context: context,
        title: state.error != null ? 'Team update failed' : 'Team updated',
        description: message,
        type: state.error != null
            ? ToastificationType.error
            : ToastificationType.success,
      );
      context.read<WorkspaceManagementCubit>().clearFeedback();
    }
  }
}
