import 'package:t2mna/core/shared/widgets/teamna_role_editor.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/role_application_policy.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class WorkspaceTeamRolesSection extends StatelessWidget {
  const WorkspaceTeamRolesSection({
    super.key,
    required this.project,
    required this.members,
    this.applications = const [],
    required this.canEditStructure,
    required this.actorId,
  });

  final ProjectWorkspaceModel project;
  final List<ProjectMemberProfile> members;
  final List<ProjectApplicationModel> applications;
  final bool canEditStructure;
  final String actorId;

  String _t(BuildContext context, String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roles = project.requiredRoles.entries.toList();
    final totalOpen = roles.fold<int>(
      0,
      (sum, e) => sum + (e.value.openSeats > 0 ? e.value.openSeats : 0),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WorkspaceSurface(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WorkspaceSectionHeader(
                title: _t(context, 'Tracks & Roles', 'المسارات والأدوار'),
                subtitle: _t(
                  context,
                  'Define team tracks, seats, and required skills.',
                  'حدد مسارات الفريق والمقاعد والمهارات المطلوبة.',
                ),
                count: roles.length,
              ),
              SizedBox(height: 12.h),
              Wrap(
                spacing: 7.w,
                runSpacing: 7.h,
                children: [
                  _StatPill(
                    icon: Icons.layers_outlined,
                    label:
                        '${project.selectedTrackIds.length} ${_t(context, 'Tracks', 'مسارات')}',
                  ),
                  _StatPill(
                    icon: Icons.badge_outlined,
                    label: '${roles.length} ${_t(context, 'Roles', 'أدوار')}',
                  ),
                  _StatPill(
                    icon: Icons.groups_outlined,
                    label: '${members.length} Members',
                  ),
                  _StatPill(
                    icon: Icons.person_add_alt_1_outlined,
                    color: totalOpen > 0 ? semantic.success : semantic.mutedText,
                    label:
                        '$totalOpen ${_t(context, 'Open Seats', 'مقاعد متاحة')}',
                  ),
                ],
              ),
              if (canEditStructure) ...[
                SizedBox(height: 14.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showAddTrackDialog(context),
                        icon: const Icon(Icons.layers_outlined, size: 17),
                        label: Text(_t(context, 'Add Track', 'إضافة مسار')),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 10.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _showRoleDialog(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(_t(context, 'Add Role', 'إضافة دور')),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          padding: EdgeInsets.symmetric(vertical: 10.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (project.selectedTrackIds.isNotEmpty) ...[
                SizedBox(height: 14.h),
                Divider(height: 1, color: semantic.divider),
                SizedBox(height: 10.h),
                Text(
                  _t(context, 'Active tracks', 'المسارات النشطة'),
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5.sp,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: project.selectedTrackIds.map((trackId) {
                    final trackName =
                        MasterTrackCatalog.catalog.findTrack(trackId)?.name ??
                        trackId;
                    return InputChip(
                      label: Text(trackName),
                      backgroundColor: semantic.selectedSurface,
                      side: BorderSide(
                        color: colors.primary.withValues(alpha: 0.20),
                      ),
                      labelStyle: WorkspaceTokens.captionStyle(
                        context: context,
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      deleteIconColor: colors.primary,
                      onDeleted: canEditStructure
                          ? () => _runWithFeedback(
                              context,
                              (cubit) => cubit.removeProjectTrack(
                                projectId: project.id,
                                actorId: actorId,
                                trackId: trackId,
                              ),
                            )
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 14.h),
        if (roles.isEmpty)
          WorkspaceSurface(
            child: WorkspaceEmptyState(
              icon: Icons.badge_outlined,
              title: _t(context, 'No roles configured yet', 'لا توجد أدوار بعد'),
              subtitle: _t(
                context,
                'Add a role to define team seats and required skills.',
                'أضف دوراً لتحديد مقاعد الفريق والمهارات المطلوبة.',
              ),
              actionLabel: canEditStructure
                  ? _t(context, 'Add Role', 'إضافة دور')
                  : null,
              onAction: canEditStructure ? () => _showRoleDialog(context) : null,
            ),
          )
        else
          ...roles.map((entry) {
            final roleId = entry.key;
            final role = entry.value;
            final assigned = members
                .where(
                  (m) => membershipMatchesRole(
                    {
                      'roleId': m.membership.roleId,
                      'role': m.membership.role,
                    },
                    roleId: roleId,
                    roleTitle: role.title,
                  ),
                )
                .length;
            final pendingApplicationCount = applications
                .where(
                  (application) =>
                      isPendingApplication({'status': application.status}) &&
                      applicationMatchesRole(
                        {
                          'roleId': application.roleId ?? '',
                          'roleTitle': application.roleTitle,
                        },
                        roleId: roleId,
                        roleTitle: role.title,
                      ),
                )
                .length;
            final hasPendingApplications = pendingApplicationCount > 0;
            final occupied = role.filledSeats > 0 || assigned > 0;
            final capacity = role.totalSeats > 0
                ? role.totalSeats
                : (role.filledSeats + role.openSeats);
            final ratio = capacity > 0
                ? (role.filledSeats / capacity).clamp(0.0, 1.0)
                : 0.0;

            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: WorkspaceSurface(
                padding: EdgeInsets.all(14.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38.w,
                          height: 38.w,
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(
                              alpha: isDark ? 0.22 : 0.11,
                            ),
                            borderRadius: BorderRadius.circular(11.r),
                          ),
                          child: Icon(
                            Icons.work_outline_rounded,
                            color: colors.primary,
                            size: 19.sp,
                          ),
                        ),
                        SizedBox(width: 11.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                role.title,
                                style: WorkspaceTokens.cardTitleStyle(
                                  context: context,
                                  fontSize: 14.5.sp,
                                ),
                              ),
                              if (role.subtitle.trim().isNotEmpty) ...[
                                SizedBox(height: 2.h),
                                Text(
                                  role.subtitle.trim(),
                                  style: WorkspaceTokens.captionStyle(
                                    context: context,
                                    fontSize: 11.5.sp,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (canEditStructure) ...[
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: colors.primary,
                            ),
                            tooltip: _t(context, 'Edit role', 'تعديل الدور'),
                            onPressed: () => _showRoleDialog(
                              context,
                              roleId: roleId,
                              existing: role,
                              occupied: occupied || hasPendingApplications,
                              pendingApplications: pendingApplicationCount,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: (occupied || hasPendingApplications)
                                  ? semantic.disabled
                                  : semantic.error,
                            ),
                            tooltip: occupied
                                ? _t(
                                    context,
                                    'Cannot delete an occupied role',
                                    'لا يمكن حذف دور مشغول',
                                  )
                                : hasPendingApplications
                                ? _t(
                                    context,
                                    'Review pending applications before deleting',
                                    'راجع الطلبات المعلقة قبل الحذف',
                                  )
                                : _t(context, 'Delete role', 'حذف الدور'),
                            onPressed: (occupied || hasPendingApplications)
                                ? null
                                : () async {
                                    final confirmed =
                                        await WorkspaceConfirmationDialog.show(
                                          context,
                                          title: _t(
                                            context,
                                            'Delete ${role.title}?',
                                            'حذف ${role.title}؟',
                                          ),
                                          message: _t(
                                            context,
                                            'This role will be permanently removed from the project.',
                                            'سيُحذف هذا الدور نهائياً من المشروع.',
                                          ),
                                          confirmLabel: _t(
                                            context,
                                            'Delete',
                                            'حذف',
                                          ),
                                          cancelLabel: _t(
                                            context,
                                            'Cancel',
                                            'إلغاء',
                                          ),
                                          isDestructive: true,
                                          icon: Icons.delete_outline_rounded,
                                        );
                                    if (!confirmed || !context.mounted) {
                                      return;
                                    }
                                    await _runWithFeedback(
                                      context,
                                      (cubit) => cubit.deleteRequiredRole(
                                        projectId: project.id,
                                        actorId: actorId,
                                        roleId: roleId,
                                      ),
                                    );
                                  },
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 11.h),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6.h,
                        backgroundColor: semantic.selectedSurface,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          role.openSeats > 0
                              ? colors.primary
                              : semantic.success,
                        ),
                      ),
                    ),
                    SizedBox(height: 7.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 4.h,
                      children: [
                        Text(
                          _t(
                            context,
                            '${role.filledSeats} filled · ${role.openSeats} available · $assigned matched',
                            '${role.filledSeats} مشغول · ${role.openSeats} متاح · $assigned مطابق',
                          ),
                          style: WorkspaceTokens.captionStyle(
                            context: context,
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.sp,
                          ),
                        ),
                        if (hasPendingApplications)
                          Text(
                            _t(
                              context,
                              '· $pendingApplicationCount pending',
                              '· $pendingApplicationCount قيد المراجعة',
                            ),
                            style: WorkspaceTokens.captionStyle(
                              context: context,
                              color: semantic.warning,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.sp,
                            ),
                          ),
                      ],
                    ),
                    if (role.skills.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 6.h,
                        children: role.skills.map((skill) {
                          final requiredSkill =
                              skill.priority == SkillPriority.mustHave;
                          final accent = requiredSkill
                              ? colors.primary
                              : semantic.textSecondary;
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: requiredSkill
                                  ? accent.withValues(
                                      alpha: isDark ? 0.20 : 0.10,
                                    )
                                  : semantic.elevatedSurface,
                              borderRadius: BorderRadius.circular(
                                WorkspaceTokens.pillRadius,
                              ),
                              border: Border.all(
                                color: requiredSkill
                                    ? accent.withValues(alpha: 0.24)
                                    : semantic.border,
                              ),
                            ),
                            child: Text(
                              '${skill.name} · ${requiredSkill ? _t(context, 'Required', 'مطلوبة') : _t(context, 'Preferred', 'مفضلة')}',
                              overflow: TextOverflow.ellipsis,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                color: accent,
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showAddTrackDialog(BuildContext context) async {
    final available = MasterTrackCatalog.tracks
        .where((t) => !project.selectedTrackIds.contains(t.id))
        .toList();
    if (available.isEmpty) return;
    final cubit = context.read<WorkspaceManagementCubit>();
    String selectedId = available.first.id;
    final trackId = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setState) {
          final semantic = ctx.appColors;
          final colors = Theme.of(ctx).colorScheme;
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Dialog(
            backgroundColor: semantic.elevatedSurface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24.r),
              side: BorderSide(color: semantic.border),
            ),
            child: Padding(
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
                          Icons.layers_outlined,
                          color: colors.primary,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          _t(context, 'Add Track', 'إضافة مسار'),
                          style: WorkspaceTokens.headingStyle(
                            context: ctx,
                            fontSize: 16.5.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  DropdownButtonFormField<String>(
                    initialValue: selectedId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: _t(context, 'Track', 'المسار'),
                      prefixIcon: const Icon(Icons.category_outlined),
                    ),
                    items: available
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => selectedId = v);
                    },
                  ),
                  SizedBox(height: 18.h),
                  Row(
                    children: [
                      Expanded(
                        child: WorkspaceSecondaryButton(
                          label: _t(context, 'Cancel', 'إلغاء'),
                          compact: true,
                          onPressed: () => Navigator.pop(dialogCtx),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: WorkspacePrimaryButton(
                          label: _t(context, 'Add', 'إضافة'),
                          compact: true,
                          onPressed: () => Navigator.pop(dialogCtx, selectedId),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    // The dialog is pushed on the root navigator. Its result can arrive after
    // the workspace route has been removed (for example, from a deep-link
    // redirect or a rapid route change), so do not reuse the route context.
    if (trackId == null || cubit.isClosed || !context.mounted) return;
    await _runWithFeedback(
      context,
      (cubit) => cubit.addProjectTrack(
        projectId: project.id,
        actorId: actorId,
        trackId: trackId,
      ),
    );
  }

  Future<void> _showRoleDialog(
    BuildContext context, {
    String? roleId,
    ProjectRequiredRoleModel? existing,
    bool occupied = false,
    int pendingApplications = 0,
  }) async {
    final cubit = context.read<WorkspaceManagementCubit>();
    final assignedCount = existing == null
        ? 0
        : members
              .where(
                (member) => membershipMatchesRole(
                  {
                    'roleId': member.membership.roleId,
                    'role': member.membership.role,
                  },
                  roleId: roleId ?? '',
                  roleTitle: existing.title,
                ),
              )
              .length;
    final minimumSeats = minimumRoleCapacity(
      storedFilledSeats: existing?.filledSeats ?? 0,
      assignedMembers: assignedCount,
      pendingApplications: pendingApplications,
    );
    final specializations = MasterTrackCatalog.tracks
        .where((track) => project.selectedTrackIds.contains(track.id))
        .expand((track) => track.specializations)
        .toList();
    final templates = <String, SuggestedRoleTemplate>{
      for (final item in specializations)
        for (final role in item.suggestedRoles) role.title.toLowerCase(): role,
    }.values.toList();
    String? success;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TeamnaRoleEditor(
        title: existing?.title ?? '',
        description: existing?.subtitle ?? '',
        seats: existing?.totalSeats ?? 1,
        minimumSeats: minimumSeats < 1 ? 1 : minimumSeats,
        skills: existing?.skills ?? const [],
        templates: templates,
        specializationIds: specializations.map((item) => item.id).toSet(),
        existingTitles: [
          for (final entry in project.requiredRoles.entries)
            if (entry.key != roleId) entry.value.title,
        ],
        lockTitle: occupied || pendingApplications > 0,
        editing: roleId != null,
        onSave: (title, description, seats, skills) async {
          if (cubit.isClosed || cubit.state.submitting) {
            return _t(
              context,
              'Another update is in progress.',
              'هناك تحديث آخر قيد التنفيذ.',
            );
          }
          cubit.clearFeedback();
          await cubit.upsertRequiredRole(
            projectId: project.id,
            actorId: actorId,
            roleId: roleId,
            title: title,
            subtitle: description,
            category: existing?.category ?? 'custom',
            totalSeats: seats,
            skillRequirements: skills.map((skill) => skill.toMap()).toList(),
          );
          if (cubit.isClosed) return 'The workspace was closed.';
          final error = cubit.state.error;
          success = cubit.state.successMessage;
          cubit.clearFeedback();
          return error;
        },
      ),
    );
    if (context.mounted && success != null) {
      _showFeedback(context, error: null, success: success);
    }
  }

  Future<void> _runWithFeedback(
    BuildContext context,
    Future<void> Function(WorkspaceManagementCubit cubit) action,
  ) async {
    final cubit = context.read<WorkspaceManagementCubit>();
    if (cubit.state.submitting) return;
    cubit.clearFeedback();
    await action(cubit);
    if (!context.mounted || cubit.isClosed) return;
    final error = cubit.state.error;
    final success = cubit.state.successMessage;
    cubit.clearFeedback();
    _showFeedback(context, error: error, success: success);
  }

  void _showFeedback(
    BuildContext context, {
    required String? error,
    required String? success,
  }) {
    final message = error ?? success;
    if (message == null || !context.mounted) return;
    AppToast.showToast(
      context: context,
      title: error == null
          ? _t(context, 'Workspace updated', 'تم تحديث مساحة العمل')
          : _t(context, 'Update failed', 'فشل التحديث'),
      description: message,
      type: error == null
          ? ToastificationType.success
          : ToastificationType.error,
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, this.icon, this.color});
  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = color ?? colors.primary;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.sp, color: accent),
            SizedBox(width: 5.w),
          ],
          Text(
            label,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: accent,
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
