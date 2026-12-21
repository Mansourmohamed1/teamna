import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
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

  /// Backend transactions in WorkspaceManagementRemoteDataSourceImpl enforce
  /// primary leader ownership for co-leader updates and member removal.
  bool get _canManage =>
      widget.showManagementActions &&
      WorkspacePermissionPolicy.canManageLeadership(widget.project, _userId);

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
                    trailing: _canManage
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(12.r),
                                onTap: () => _showInviteDialog(context),
                                child: const WorkspaceStatusBadge(
                                  label: 'Invite',
                                  color: AppColors.primaryColor,
                                  backgroundColor: AppColors.lightPurpleColor,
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
            Expanded(child: _body(context, state, filteredMembers)),
          ],
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    WorkspaceManagementState state,
    List<ProjectMemberProfile> members,
  ) {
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
        final canManageMember = _canManage && !isSelf;
        return WorkspaceMemberCard(
          member: member,
          isCurrentUser: isSelf,
          onTap: () => _openDetails(context, member),
          trailing: canManageMember
              ? PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 20.sp,
                    color: AppColors.greyColor,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  onSelected: (action) {
                    if (action == 'profile') {
                      _openDetails(context, member);
                    } else if (action == 'access') {
                      _showAccess(context, member);
                    } else if (action == 'remove') {
                      _confirmRemove(context, member);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'profile',
                      child: Text('View profile'),
                    ),
                    PopupMenuItem(
                      value: 'access',
                      child: Text('Co-leader access'),
                    ),
                    PopupMenuItem(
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

  void _openDetails(BuildContext context, ProjectMemberProfile member) {
    final cubit = context.read<WorkspaceManagementCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: MemberDetailsScreen(
            member: member,
            project: widget.project,
            actorId: _userId,
            canManage: _canManage,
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
    final roleController = TextEditingController(text: 'Member');
    final cubit = context.read<WorkspaceManagementCubit>();
    String? inviteUrl;
    String? errorMsg;
    bool generating = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Invite Member'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: roleController,
                decoration: const InputDecoration(
                  labelText: 'Role title',
                  hintText: 'e.g. Flutter Developer',
                ),
              ),
              if (errorMsg != null) ...[
                SizedBox(height: 8.h),
                Text(
                  errorMsg!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
              if (inviteUrl != null) ...[
                SizedBox(height: 12.h),
                SelectableText(
                  inviteUrl!,
                  style: TextStyle(fontSize: 12.sp),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 8.w,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy_outlined, size: 16),
                      label: const Text('Copy Link'),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: inviteUrl!));
                        if (ctx.mounted) {
                          AppToast.showToast(
                            context: ctx,
                            title: 'Copied',
                            description: 'Invitation link copied to clipboard.',
                            type: ToastificationType.success,
                          );
                        }
                      },
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.share_outlined, size: 16),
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            if (inviteUrl == null)
              ElevatedButton(
                onPressed: generating
                    ? null
                    : () async {
                        setDialogState(() {
                          generating = true;
                          errorMsg = null;
                        });
                        try {
                          final url = await cubit.createProjectInvitation(
                            projectId: widget.project.id,
                            actorId: _userId,
                            roleTitle: roleController.text.trim().isEmpty
                                ? 'Member'
                                : roleController.text.trim(),
                          );
                          setDialogState(() {
                            inviteUrl = url;
                            generating = false;
                          });
                        } catch (e) {
                          setDialogState(() {
                            errorMsg = e.toString().replaceFirst(
                              'Exception: ',
                              '',
                            );
                            generating = false;
                          });
                        }
                      },
                child: Text(generating ? 'Generating...' : 'Generate Link'),
              ),
          ],
        ),
      ),
    );
    roleController.dispose();
  }

  void _feedback(BuildContext context, WorkspaceManagementState state) {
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
