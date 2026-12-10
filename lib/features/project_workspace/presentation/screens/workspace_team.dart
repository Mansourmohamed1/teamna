import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';

class WorkspaceTeam extends StatefulWidget {
  const WorkspaceTeam({
    super.key,
    required this.project,
    this.showManagementActions = true,
  });
  final ProjectWorkspaceModel project;
  final bool showManagementActions;
  @override
  State<WorkspaceTeam> createState() => _WorkspaceTeamState();
}

class _WorkspaceTeamState extends State<WorkspaceTeam> {
  String _query = '';
  String? _role;
  String get _userId => FirebaseAuth.instance.currentUser?.uid ?? '';
  bool get _canManage =>
      widget.showManagementActions && widget.project.createdByUserId == _userId;

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
    listenWhen: (oldState, newState) =>
        oldState.error != newState.error ||
        oldState.successMessage != newState.successMessage,
    listener: _feedback,
    builder: (context, state) {
      final roles =
          state.members
              .map((member) => member.membership.role)
              .where((role) => role.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
      final members = state.members.where((member) {
        return (_role == null || member.membership.role == _role) &&
            '${member.displayName} ${member.subtitle} ${member.membership.role}'
                .toLowerCase()
                .contains(_query.toLowerCase());
      }).toList();
      return Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppDesign.padding,
              12,
              AppDesign.padding,
              8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Team',
                            style: TextStyles.title2.copyWith(
                              color: AppColors.primaryColor,
                            ),
                          ),
                          Text(
                            '${state.members.length} project members',
                            style: TextStyles.caption2.copyWith(
                              color: AppColors.greyColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_canManage)
                      const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: AppColors.primaryColor,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search team',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (roles.isNotEmpty)
                  SizedBox(
                    height: 42,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _role == null,
                          onSelected: (_) => setState(() => _role = null),
                        ),
                        const SizedBox(width: 7),
                        ...roles.map(
                          (role) => Padding(
                            padding: const EdgeInsetsDirectional.only(end: 7),
                            child: ChoiceChip(
                              label: Text(role),
                              selected: _role == role,
                              onSelected: (_) => setState(() => _role = role),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _body(state, members)),
        ],
      );
    },
  );

  Widget _body(
    WorkspaceManagementState state,
    List<ProjectMemberProfile> members,
  ) {
    if (state.loading && state.members.isEmpty)
      return const Center(child: CircularProgressIndicator());
    if (state.error != null && state.members.isEmpty)
      return _TeamMessage(state.error!, Icons.cloud_off_rounded);
    if (members.isEmpty)
      return const _TeamMessage(
        'No team members match this view.',
        Icons.groups_outlined,
      );
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(AppDesign.padding, 6, AppDesign.padding, 96),
      itemCount: members.length,
      separatorBuilder: (_, __) => const SizedBox(height: 9),
      itemBuilder: (_, index) => _MemberCard(
        member: members[index],
        project: widget.project,
        actorId: _userId,
        canManage: _canManage,
      ),
    );
  }

  void _feedback(BuildContext context, WorkspaceManagementState state) {
    final message = state.error ?? state.successMessage;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
      context.read<WorkspaceManagementCubit>().clearFeedback();
    }
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.project,
    required this.actorId,
    required this.canManage,
  });
  final ProjectMemberProfile member;
  final ProjectWorkspaceModel project;
  final String actorId;
  final bool canManage;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _showDetails(context),
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryColor.withValues(alpha: .08),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.lightPurpleColor,
            backgroundImage: member.profile?.photoUrl?.isNotEmpty == true
                ? NetworkImage(member.profile!.photoUrl!)
                : null,
            child: member.profile?.photoUrl?.isNotEmpty == true
                ? null
                : Text(
                    member.profile?.initials.isNotEmpty == true
                        ? member.profile!.initials
                        : '?',
                    style: const TextStyle(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName,
                  style: TextStyles.caption.copyWith(
                    color: AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  member.subtitle.isEmpty ? 'Project member' : member.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.greyColor,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  children: [
                    _RoleChip(
                      member.isLeader
                          ? 'Leader'
                          : member.isCoLeader
                          ? 'Co-leader'
                          : member.membership.role,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (canManage && member.userId != actorId)
            PopupMenuButton<String>(
              onSelected: (action) => action == 'access'
                  ? _showAccess(context)
                  : _confirmRemove(context),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'access', child: Text('Co-leader access')),
                PopupMenuItem(
                  value: 'remove',
                  child: Text('Remove from project'),
                ),
              ],
            ),
        ],
      ),
    ),
  );

  void _showDetails(BuildContext context) => showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => SafeArea(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: AppColors.backgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.lightPurpleColor,
                  backgroundImage: member.profile?.photoUrl?.isNotEmpty == true
                      ? NetworkImage(member.profile!.photoUrl!)
                      : null,
                  child: member.profile?.photoUrl?.isNotEmpty == true
                      ? null
                      : Text(
                          member.profile?.initials.isNotEmpty == true
                              ? member.profile!.initials
                              : member.displayName.substring(0, 1),
                          style: TextStyles.caption.copyWith(
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.displayName,
                        style: TextStyles.title2.copyWith(
                          color: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        member.subtitle,
                        style: TextStyles.caption2.copyWith(
                          color: AppColors.greyColor,
                        ),
                      ),
                    ],
                  ),
                ),
                _RoleChip(
                  member.isLeader
                      ? 'Leader'
                      : member.isCoLeader
                      ? 'Co-leader'
                      : member.membership.role,
                ),
              ],
            ),
            if ((member.profile?.bio ?? '').isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(member.profile!.bio),
            ],
            if ((member.profile?.skills ?? const <String>[]).isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: member.profile!.skills
                    .map((skill) => Chip(label: Text(skill)))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  void _showAccess(BuildContext context) {
    var coLeader = member.isCoLeader;
    final permissions = Map<String, bool>.from(member.permissions);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.backgroundColor,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Co-leader access',
                  style: TextStyles.title2.copyWith(
                    color: AppColors.primaryColor,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Permissions apply only to this project.',
                  style: TextStyles.caption2.copyWith(
                    color: AppColors.greyColor,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Make co-leader'),
                  value: coLeader,
                  onChanged: (value) => setSheetState(() => coLeader = value),
                ),
                if (coLeader)
                  ...WorkspacePermission.values.map(
                    (permission) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_permissionLabel(permission)),
                      value: permissions[permission.name] ?? false,
                      onChanged: (value) => setSheetState(
                        () => permissions[permission.name] = value ?? false,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () async {
                    await context
                        .read<WorkspaceManagementCubit>()
                        .updateMemberLeadership(
                          projectId: project.id,
                          actorId: actorId,
                          memberId: member.userId,
                          leadershipRole: coLeader
                              ? WorkspaceLeadershipRole.coLeader
                              : WorkspaceLeadershipRole.member,
                          permissions: coLeader ? permissions : {},
                        );
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  },
                  child: const Text('Save access'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmRemove(BuildContext context) => showDialog(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Remove member?'),
      content: Text(
        '${member.displayName} will no longer have access. Historical tasks and comments are preserved.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(dialog);
            context.read<WorkspaceManagementCubit>().removeMember(
              projectId: project.id,
              actorId: actorId,
              memberId: member.userId,
            );
          },
          child: const Text('Remove'),
        ),
      ],
    ),
  );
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

class _RoleChip extends StatelessWidget {
  const _RoleChip(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.lightPurpleColor,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        color: AppColors.primaryColor,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _TeamMessage extends StatelessWidget {
  const _TeamMessage(this.message, this.icon);
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: AppColors.primaryColor),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyles.caption.copyWith(color: AppColors.greyColor),
          ),
        ],
      ),
    ),
  );
}
