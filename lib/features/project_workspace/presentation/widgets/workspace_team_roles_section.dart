import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class WorkspaceTeamRolesSection extends StatelessWidget {
  const WorkspaceTeamRolesSection({
    super.key,
    required this.project,
    required this.members,
    required this.canEditStructure,
    required this.actorId,
  });

  final ProjectWorkspaceModel project;
  final List<ProjectMemberProfile> members;
  final bool canEditStructure;
  final String actorId;

  @override
  Widget build(BuildContext context) {
    final roles = project.requiredRoles.entries.toList();
    final totalOpen = roles.fold<int>(
      0,
      (sum, e) => sum + (e.value.openSeats > 0 ? e.value.openSeats : 0),
    );

    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: WorkspaceSectionHeader(
                  title: 'Tracks & Roles',
                  count: roles.length,
                ),
              ),
              if (canEditStructure) ...[
                TextButton.icon(
                  onPressed: () => _showAddTrackDialog(context),
                  icon: const Icon(Icons.layers_outlined, size: 16),
                  label: const Text('Add Track'),
                ),
                TextButton.icon(
                  onPressed: () => _showRoleDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Role'),
                ),
              ],
            ],
          ),
          SizedBox(height: 6.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              _StatPill(label: '${project.selectedTrackIds.length} Tracks'),
              _StatPill(label: '${roles.length} Roles'),
              _StatPill(label: '${members.length} Members'),
              _StatPill(label: '$totalOpen Open Seats'),
            ],
          ),
          if (project.selectedTrackIds.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: project.selectedTrackIds.map((trackId) {
                final trackName =
                    MasterTrackCatalog.catalog.findTrack(trackId)?.name ??
                    trackId;
                return InputChip(
                  label: Text(trackName),
                  onDeleted: canEditStructure
                      ? () => context
                            .read<WorkspaceManagementCubit>()
                            .removeProjectTrack(
                              projectId: project.id,
                              actorId: actorId,
                              trackId: trackId,
                            )
                      : null,
                );
              }).toList(),
            ),
          ],
          SizedBox(height: 12.h),
          if (roles.isEmpty)
            Text(
              'No roles configured yet. Add a role to define team seats.',
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.sp,
              ),
            )
          else
            ...roles.map((entry) {
              final roleId = entry.key;
              final role = entry.value;
              final assigned = members
                  .where(
                    (m) =>
                        m.membership.role.trim().toLowerCase() ==
                        role.title.trim().toLowerCase(),
                  )
                  .length;
              return Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: WorkspaceTokens.softSurfaceTint,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            role.title,
                            style: WorkspaceTokens.cardTitleStyle(
                              context: context,
                              fontSize: 14.sp,
                            ),
                          ),
                          if (role.subtitle.isNotEmpty)
                            Text(
                              role.subtitle,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 11.5.sp,
                              ),
                            ),
                          SizedBox(height: 4.h),
                          Text(
                            '${role.filledSeats} filled · ${role.openSeats} available · $assigned matched',
                            style: WorkspaceTokens.captionStyle(
                              context: context,
                              fontSize: 11.sp,
                            ).copyWith(color: AppColors.primaryColor),
                          ),
                        ],
                      ),
                    ),
                    if (canEditStructure) ...[
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _showRoleDialog(
                          context,
                          roleId: roleId,
                          existing: role,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        onPressed: role.filledSeats > 0
                            ? null
                            : () => context
                                  .read<WorkspaceManagementCubit>()
                                  .deleteRequiredRole(
                                    projectId: project.id,
                                    actorId: actorId,
                                    roleId: roleId,
                                  ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _showAddTrackDialog(BuildContext context) async {
    final available = MasterTrackCatalog.tracks
        .where((t) => !project.selectedTrackIds.contains(t.id))
        .toList();
    if (available.isEmpty) return;
    String selectedId = available.first.id;
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Track'),
          content: DropdownButtonFormField<String>(
            initialValue: selectedId,
            items: available
                .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => selectedId = v);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogCtx);
                await context.read<WorkspaceManagementCubit>().addProjectTrack(
                  projectId: project.id,
                  actorId: actorId,
                  trackId: selectedId,
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRoleDialog(
    BuildContext context, {
    String? roleId,
    ProjectRequiredRoleModel? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final seatsCtrl = TextEditingController(
      text: '${existing?.totalSeats ?? 1}',
    );

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(roleId == null ? 'Add Role' : 'Edit Role'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Role title'),
            ),
            TextField(
              controller: subtitleCtrl,
              decoration: const InputDecoration(labelText: 'Requirements'),
            ),
            TextField(
              controller: seatsCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Total seats (min ${existing?.filledSeats ?? 0})',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final seats = int.tryParse(seatsCtrl.text.trim()) ?? -1;
              Navigator.pop(dialogCtx);
              await context.read<WorkspaceManagementCubit>().upsertRequiredRole(
                projectId: project.id,
                actorId: actorId,
                roleId: roleId,
                title: titleCtrl.text.trim(),
                subtitle: subtitleCtrl.text.trim(),
                category: existing?.category ?? 'custom',
                totalSeats: seats,
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    titleCtrl.dispose();
    subtitleCtrl.dispose();
    seatsCtrl.dispose();
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.lightPurpleColor.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        label,
        style: WorkspaceTokens.captionStyle(
          context: context,
          fontSize: 11.sp,
        ).copyWith(color: AppColors.primaryColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}
