import 'dart:math';

import 'package:t2mna/core/shared/widgets/form_controllers.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_information_editor.dart';
import 'package:t2mna/core/shared/widgets/local_date_time_picker.dart';
import 'package:t2mna/core/shared/recruitment_edit.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_team_roles_section.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/workspace_team.dart';

class ProjectSettingsScreen extends StatefulWidget {
  const ProjectSettingsScreen({
    super.key,
    required this.project,
    required this.isLeader,
    this.canManageRecruitment,
    this.canManageRoles,
    required this.onOpenHandoffs,
    this.currentUserId,
    this.mediaUploadService,
    this.imagePickerOverride,
  });

  final ProjectWorkspaceModel project;

  /// General project-information edit access. Kept for route compatibility.
  final bool isLeader;

  /// Recruitment and role management are separate Co-Leader grants.
  /// Existing callers that only pass [isLeader] retain their former behavior.
  final bool? canManageRecruitment;
  final bool? canManageRoles;
  final VoidCallback onOpenHandoffs;
  final String? currentUserId;
  final MediaUploadService? mediaUploadService;
  final Future<String?> Function()? imagePickerOverride;

  @override
  State<ProjectSettingsScreen> createState() => _ProjectSettingsScreenState();
}

class _ProjectSettingsScreenState extends State<ProjectSettingsScreen> {
  late String _projectName = widget.project.projectName;
  late String _problemStatement = widget.project.problemStatement;
  late String _domainId = widget.project.domainId;
  late String _projectUrl = widget.project.projectUrl;
  late String _status = widget.project.status.isEmpty
      ? 'draft'
      : widget.project.status;
  late String _recruitmentStatus = widget.project.recruitmentStatus;
  late bool _acceptingApplications = widget.project.acceptingApplications;
  late DateTime? _recruitmentOpensAt = widget.project.recruitmentOpensAt;
  late DateTime? _recruitmentDeadline = widget.project.recruitmentDeadline;
  late bool _allowFriendInvites = widget.project.allowFriendInvites;
  late int _weeklyHours = widget.project.commitment.weeklyHours;
  late int _durationWeeks = widget.project.commitment.durationWeeks;
  late bool _requireExitHandoff = widget.project.commitment.requireExitHandoff;
  late String? _coverImageUrl = widget.project.coverImageUrl;
  String? _pendingTransferTargetUid;
  String? _pendingTransferKey;
  bool _archiveActionPending = false;

  String _t(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  bool get _isPrimaryLeader => widget.project.createdByUserId == _userId;
  bool get _mayManageRecruitment =>
      widget.canManageRecruitment ?? widget.isLeader;
  bool get _mayManageRoles => widget.canManageRoles ?? widget.isLeader;

  @override
  void didUpdateWidget(covariant ProjectSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id) {
      _syncAllSettingsFromProject(widget.project);
      return;
    }

    // Workspace project snapshots can refresh while Settings stays mounted.
    // Rebase only fields that still match the previous snapshot so a local
    // edit is not discarded, while untouched controls do not remain stale or
    // later write an older server value back over the refreshed document.
    final previous = oldWidget.project;
    final next = widget.project;
    if (_projectName == previous.projectName) _projectName = next.projectName;
    if (_problemStatement == previous.problemStatement) {
      _problemStatement = next.problemStatement;
    }
    if (_domainId == previous.domainId) _domainId = next.domainId;
    if (_projectUrl == previous.projectUrl) _projectUrl = next.projectUrl;
    final previousStatus = previous.status.isEmpty ? 'draft' : previous.status;
    final nextStatus = next.status.isEmpty ? 'draft' : next.status;
    if (_status == previousStatus) _status = nextStatus;
    if (_recruitmentStatus == previous.recruitmentStatus) {
      _recruitmentStatus = next.recruitmentStatus;
    }
    if (_acceptingApplications == previous.acceptingApplications) {
      _acceptingApplications = next.acceptingApplications;
    }
    if (_recruitmentOpensAt == previous.recruitmentOpensAt) {
      _recruitmentOpensAt = next.recruitmentOpensAt;
    }
    if (_recruitmentDeadline == previous.recruitmentDeadline) {
      _recruitmentDeadline = next.recruitmentDeadline;
    }
    if (_allowFriendInvites == previous.allowFriendInvites) {
      _allowFriendInvites = next.allowFriendInvites;
    }
    if (_weeklyHours == previous.commitment.weeklyHours) {
      _weeklyHours = next.commitment.weeklyHours;
    }
    if (_durationWeeks == previous.commitment.durationWeeks) {
      _durationWeeks = next.commitment.durationWeeks;
    }
    if (_requireExitHandoff == previous.commitment.requireExitHandoff) {
      _requireExitHandoff = next.commitment.requireExitHandoff;
    }
    if (_coverImageUrl == previous.coverImageUrl) {
      _coverImageUrl = next.coverImageUrl;
    }
  }

  void _syncAllSettingsFromProject(ProjectWorkspaceModel project) {
    _projectName = project.projectName;
    _problemStatement = project.problemStatement;
    _domainId = project.domainId;
    _projectUrl = project.projectUrl;
    _status = project.status.isEmpty ? 'draft' : project.status;
    _recruitmentStatus = project.recruitmentStatus;
    _acceptingApplications = project.acceptingApplications;
    _recruitmentOpensAt = project.recruitmentOpensAt;
    _recruitmentDeadline = project.recruitmentDeadline;
    _allowFriendInvites = project.allowFriendInvites;
    _weeklyHours = project.commitment.weeklyHours;
    _durationWeeks = project.commitment.durationWeeks;
    _requireExitHandoff = project.commitment.requireExitHandoff;
    _coverImageUrl = project.coverImageUrl;
  }

  ProjectWorkspaceModel get _currentModel => ProjectWorkspaceModel(
    id: widget.project.id,
    projectName: _projectName,
    projectUrl: _projectUrl,
    problemStatement: _problemStatement,
    domainId: _domainId,
    status: _status,
    recruitmentStatus: _recruitmentStatus,
    acceptingApplications: _acceptingApplications,
    recruitmentOpensAt: _recruitmentOpensAt,
    recruitmentDeadline: _recruitmentDeadline,
    allowFriendInvites: _allowFriendInvites,
    coverImageUrl: _coverImageUrl,
    createdByUserId: widget.project.createdByUserId,
    selectedTrackIds: widget.project.selectedTrackIds,
    customTracks: widget.project.customTracks,
    techStack: widget.project.techStack,
    totalOpenSeats: widget.project.totalOpenSeats,
    commitment: ProjectCommitmentModel(
      durationType: widget.project.commitment.durationType,
      durationWeeks: _durationWeeks,
      requireExitHandoff: _requireExitHandoff,
      term: widget.project.commitment.term,
      weeklyHours: _weeklyHours,
    ),
    members: widget.project.members,
    requiredRoles: widget.project.requiredRoles,
  );

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
          _t('Project Settings', 'إعدادات المشروع'),
          style: WorkspaceTokens.headingStyle(
            context: context,
            fontSize: 18.sp,
          ),
        ),
      ),
      body: BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
        listenWhen: (prev, curr) =>
            (curr.error != null && curr.error != prev.error) ||
            (curr.successMessage != null &&
                curr.successMessage != prev.successMessage),
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent == false) return;
          final msg = state.error ?? state.successMessage;
          if (msg != null) {
            AppToast.showToast(
              context: context,
              title: state.error != null
                  ? _t('Update failed', 'فشل التحديث')
                  : _t('Project updated', 'تم تحديث المشروع'),
              description: msg,
              type: state.error != null
                  ? ToastificationType.error
                  : ToastificationType.success,
            );
            context.read<WorkspaceManagementCubit>().clearFeedback();
          }
        },
        builder: (context, state) {
          final semantic = context.appColors;
          final colors = Theme.of(context).colorScheme;
          final roles = widget.project.requiredRoles.values.toList();
          final openSeats = roles.fold<int>(
            0,
            (total, r) => total + (r.openSeats > 0 ? r.openSeats : 0),
          );
          final effectiveRecruitment = _currentModel
              .effectiveRecruitmentStateAt(DateTime.now().toUtc());
          final (recLabel, recShortLabel, recColor) = switch (effectiveRecruitment) {
            EffectiveRecruitmentState.open => (
              _t('Recruitment open', 'التقديم مفتوح'),
              _t('Open', 'مفتوح'),
              semantic.success,
            ),
            EffectiveRecruitmentState.scheduled => (
              _t('Scheduled', 'مجدول'),
              _t('Scheduled', 'مجدول'),
              colors.primary,
            ),
            EffectiveRecruitmentState.paused => (
              _t('Paused', 'متوقف مؤقتاً'),
              _t('Paused', 'متوقف'),
              semantic.warning,
            ),
            EffectiveRecruitmentState.closed => (
              _t('Recruitment closed', 'التقديم مغلق'),
              _t('Closed', 'مغلق'),
              semantic.error,
            ),
          };
          final statusColor = _statusColor(context, _status);
          final commitmentBadge = _weeklyHours > 0 || _durationWeeks > 0
              ? [
                  if (_weeklyHours > 0)
                    _t('${_weeklyHours}h/w', '$_weeklyHours س/أ'),
                  if (_durationWeeks > 0)
                    _t('${_durationWeeks}w', '$_durationWeeks أ'),
                ].join(' · ')
              : null;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppDesign.padding,
                  8.h,
                  AppDesign.padding,
                  36.h,
                ),
                children: [
                  _OverviewHeaderCard(
                    projectName: _projectName,
                    domain: _domainId,
                    status: _status,
                    statusColor: statusColor,
                    description: _problemStatement,
                    recruitmentLabel: recLabel,
                    recruitmentColor: recColor,
                    coverImageUrl: _coverImageUrl,
                    membersCount: state.members.isNotEmpty
                        ? state.members.length
                        : widget.project.members.length,
                    rolesCount: roles.length,
                    openSeats: openSeats,
                    weeklyHours: _weeklyHours,
                    durationWeeks: _durationWeeks,
                  ),
                  SizedBox(height: 16.h),
                  _SettingsGroup(
                    title: _t('Project details', 'تفاصيل المشروع'),
                    icon: Icons.tune_rounded,
                    children: [
                      _SettingsDestination(
                        icon: Icons.edit_note_rounded,
                        accentColor: colors.primary,
                        title: _t('Project information', 'معلومات المشروع'),
                        subtitle: _t(
                          'Name, description, domain, cover and URL',
                          'الاسم والوصف والمجال والصورة والرابط',
                        ),
                        readOnly: !widget.isLeader,
                        onTap: widget.isLeader
                            ? () => _openGeneralInfoEditor(context)
                            : null,
                      ),
                      _SettingsDestination(
                        icon: Icons.schedule_rounded,
                        accentColor: colors.primary,
                        title: _t(
                          'Commitment & timeline',
                          'الالتزام والجدول الزمني',
                        ),
                        subtitle: _t(
                          'Weekly hours, duration and exit handoff',
                          'الساعات الأسبوعية والمدة وتسليم المهام',
                        ),
                        trailingBadge: commitmentBadge,
                        readOnly: !widget.isLeader,
                        onTap: widget.isLeader
                            ? () => _openCommitmentEditor(context)
                            : null,
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  _SettingsGroup(
                    title: _t('Recruitment & team', 'التوظيف والفريق'),
                    icon: Icons.groups_2_outlined,
                    children: [
                      _SettingsDestination(
                        icon: Icons.how_to_reg_outlined,
                        accentColor: recColor,
                        title: _t('Recruitment settings', 'إعدادات التقديم'),
                        subtitle:
                            '${_fmtLocal(_recruitmentOpensAt)} – ${_fmtLocal(_recruitmentDeadline)}',
                        trailingBadge: recShortLabel,
                        trailingBadgeColor: recColor,
                        readOnly: !_mayManageRecruitment,
                        onTap: _mayManageRecruitment
                            ? () => _openRecruitmentEditor(context)
                            : null,
                      ),
                      _SettingsDestination(
                        icon: Icons.groups_outlined,
                        accentColor: colors.primary,
                        title: _t('Team & roles', 'الفريق والأدوار'),
                        subtitle: _t(
                          '${roles.length} roles · ${state.members.length} members · $openSeats available seats',
                          '${roles.length} أدوار · ${state.members.length} أعضاء · $openSeats مقاعد متاحة',
                        ),
                        trailingBadge: openSeats > 0
                            ? _t('$openSeats open', '$openSeats متاح')
                            : null,
                        onTap: () => _openTeamManagement(context),
                      ),
                      _SettingsDestination(
                        icon: Icons.assignment_outlined,
                        accentColor: semantic.info,
                        title: _t('Handoffs', 'تسليم المهام'),
                        subtitle: _t(
                          'Review team handoff records',
                          'مراجعة سجلات تسليم المهام',
                        ),
                        onTap: widget.onOpenHandoffs,
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  _SettingsGroup(
                    title: _t('Project lifecycle', 'دورة حياة المشروع'),
                    icon: Icons.timeline_rounded,
                    children: [
                      _SettingsDestination(
                        icon: Icons.flag_outlined,
                        accentColor: statusColor,
                        title: _t('Project status', 'حالة المشروع'),
                        subtitle: _t(
                          _status == 'completed'
                              ? 'Completed projects stay in history. Archive it to hide it from your completed list.'
                              : 'Current status · ${_status.toUpperCase()}',
                          _status == 'completed'
                              ? 'تبقى المشاريع المكتملة في السجل. أرشفه لإخفائه من قائمة المشاريع المكتملة.'
                              : 'الحالة الحالية · ${_status.toUpperCase()}',
                        ),
                        trailingBadge: _status.toUpperCase(),
                        trailingBadgeColor: statusColor,
                        readOnly: !_isPrimaryLeader || _status == 'completed',
                        onTap: _isPrimaryLeader && _status != 'completed'
                            ? () => _openStatusEditor(context)
                            : null,
                      ),
                      if (_isPrimaryLeader)
                        _SettingsDestination(
                          icon: _status == 'archived'
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                          accentColor: _status == 'archived'
                              ? semantic.success
                              : semantic.warning,
                          title: _status == 'archived'
                              ? _t('Restore project', 'استعادة المشروع')
                              : _t('Archive project', 'أرشفة المشروع'),
                          subtitle: _t(
                            'Keep project history and manage visibility',
                            'احتفظ بسجل المشروع وتحكم في ظهوره',
                          ),
                          onTap: state.submitting || _archiveActionPending
                              ? null
                              : _toggleArchiveProject,
                        ),
                    ],
                  ),
                  if (_isPrimaryLeader) ...[
                    SizedBox(height: 14.h),
                    _SettingsGroup(
                      title: _t(
                        'Ownership & administration',
                        'الملكية والإدارة',
                      ),
                      icon: Icons.shield_outlined,
                      children: [
                        _SettingsDestination(
                          icon: Icons.admin_panel_settings_outlined,
                          accentColor: colors.primary,
                          title: _t(
                            'Co-leader permissions',
                            'صلاحيات القادة المشاركين',
                          ),
                          subtitle: _t(
                            'Configure which workspace actions each co-leader can perform',
                            'حدد إجراءات مساحة العمل المسموح لكل قائد مشارك بتنفيذها',
                          ),
                          onTap: () => _openLeadershipManagement(context),
                        ),
                        _SettingsDestination(
                          icon: Icons.swap_horiz_rounded,
                          accentColor: semantic.error,
                          title: _t(
                            'Transfer project ownership',
                            'نقل ملكية المشروع',
                          ),
                          subtitle: state.submitting
                              ? _t('Transfer in progress…', 'جارٍ نقل الملكية…')
                              : _t(
                                  'Choose an active project member and confirm the transfer',
                                  'اختر عضواً نشطاً في المشروع وأكد نقل الملكية',
                                ),
                          trailingBadge: _t('Owner', 'المالك'),
                          trailingBadgeColor: semantic.warning,
                          onTap: state.submitting
                              ? null
                              : () => _openOwnershipTransfer(
                                  context,
                                  state.members,
                                ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  String _fmtLocal(DateTime? utc) {
    if (utc == null) return _t('Not set', 'غير محدد');
    final l = utc.toLocal();
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatMediumDate(l)} ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(l))}';
  }

  String _newOwnershipOperationKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> _openOwnershipTransfer(
    BuildContext context,
    List<ProjectMemberProfile> members,
  ) async {
    final candidates = members.where((member) {
      final status = member.membership.status.trim().toLowerCase();
      return member.userId != _userId &&
          member.membership.isActive &&
          !{'removed', 'left', 'inactive'}.contains(status);
    }).toList();
    if (candidates.isEmpty) {
      AppToast.showToast(
        context: context,
        title: _t('No eligible member', 'لا يوجد عضو مؤهل'),
        description: _t(
          'Add an active project member before transferring ownership.',
          'أضف عضواً نشطاً للمشروع قبل نقل الملكية.',
        ),
        type: ToastificationType.warning,
      );
      return;
    }

    var selectedUid =
        candidates.any((member) => member.userId == _pendingTransferTargetUid)
        ? _pendingTransferTargetUid
        : null;
    final targetUid = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final semantic = dialogContext.appColors;
          final colors = Theme.of(dialogContext).colorScheme;
          final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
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
                        width: 44.w,
                        height: 44.w,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Icon(
                          Icons.swap_horiz_rounded,
                          color: colors.primary,
                          size: 22.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('Choose the new owner', 'اختر المالك الجديد'),
                              style: WorkspaceTokens.headingStyle(
                                context: dialogContext,
                                fontSize: 16.5.sp,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              _t(
                                'Step 1 of 2 · Select an active member',
                                'الخطوة 1 من 2 · اختر عضواً نشطاً',
                              ),
                              style: WorkspaceTokens.captionStyle(
                                context: dialogContext,
                                fontSize: 11.5.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  DropdownButtonFormField<String>(
                    initialValue: selectedUid,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: _t('New owner', 'المالك الجديد'),
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                    ),
                    items: [
                      for (final member in candidates)
                        DropdownMenuItem(
                          value: member.userId,
                          child: Text(
                            '${member.displayName} · ${member.subtitle}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      setDialogState(() => selectedUid = value);
                      if (value != _pendingTransferTargetUid) {
                        _pendingTransferTargetUid = value;
                        _pendingTransferKey = value == null
                            ? null
                            : _newOwnershipOperationKey();
                      }
                    },
                  ),
                  SizedBox(height: 18.h),
                  Row(
                    children: [
                      Expanded(
                        child: WorkspaceSecondaryButton(
                          label: _t('Cancel', 'إلغاء'),
                          compact: true,
                          onPressed: () => Navigator.of(dialogContext).pop(),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: WorkspacePrimaryButton(
                          label: _t('Continue', 'متابعة'),
                          compact: true,
                          onPressed: selectedUid == null
                              ? null
                              : () => Navigator.of(
                                  dialogContext,
                                ).pop(selectedUid),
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
    if (!context.mounted || targetUid == null) return;

    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: _t('Confirm ownership transfer', 'تأكيد نقل الملكية'),
      message: _t(
        'This will make the selected member the project owner. You will remain a project member, but owner-only controls will move to them.',
        'سيصبح العضو المحدد مالك المشروع. ستبقى عضواً، لكن صلاحيات المالك ستنتقل إليه.',
      ),
      confirmLabel: _t('Transfer', 'نقل الملكية'),
      cancelLabel: _t('Cancel', 'إلغاء'),
      isDestructive: true,
      icon: Icons.warning_amber_rounded,
    );
    if (!context.mounted || confirmed != true) return;

    if (_pendingTransferTargetUid != targetUid || _pendingTransferKey == null) {
      _pendingTransferTargetUid = targetUid;
      _pendingTransferKey = _newOwnershipOperationKey();
    }
    final succeeded = await context
        .read<WorkspaceManagementCubit>()
        .transferProjectOwnership(
          projectId: widget.project.id,
          targetUid: targetUid,
          idempotencyKey: _pendingTransferKey!,
        );
    if (!context.mounted || !succeeded) return;
    _pendingTransferTargetUid = null;
    _pendingTransferKey = null;
    await Navigator.of(context).maybePop(true);
  }

  Future<void> _openGeneralInfoEditor(BuildContext context) async {
    final cubit = context.read<WorkspaceManagementCubit>();
    final upload =
        widget.mediaUploadService ??
        (sl.isRegistered<MediaUploadService>()
            ? sl<MediaUploadService>()
            : null);
    final changes = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => ProjectInformationEditor(
          project: _currentModel,
          uploadService: upload,
          imagePickerOverride: widget.imagePickerOverride,
          onSave: (changes) async {
            if (cubit.state.submitting || changes.isEmpty) return false;
            final updates = Map<String, dynamic>.from(changes);
            if (updates.containsKey('coverImage') &&
                updates['coverImage'] == null) {
              updates.addAll({
                'coverImage': FieldValue.delete(),
                'projectImage': FieldValue.delete(),
                'imageUrl': FieldValue.delete(),
              });
            }
            await cubit.updateProject(
              widget.project.id,
              updates,
              actorId: _userId,
            );
            return cubit.state.error == null;
          },
        ),
      ),
    );
    if (!context.mounted || changes == null) return;
    setState(() {
      _projectName = changes['projectName'] as String? ?? _projectName;
      _problemStatement =
          changes['problemStatement'] as String? ?? _problemStatement;
      _domainId = changes['domainId'] as String? ?? _domainId;
      _projectUrl = changes['projectUrl'] as String? ?? _projectUrl;
      if (changes.containsKey('coverImage')) {
        _coverImageUrl = changes['coverImage'] as String?;
      }
    });
    cubit.clearFeedback();
    AppToast.showToast(
      context: context,
      title: _t('Project updated', 'تم تحديث المشروع'),
      description: _t(
        'Project information saved.',
        'تم حفظ معلومات المشروع.',
      ),
      type: ToastificationType.success,
    );
  }

  Future<void> _openCommitmentEditor(BuildContext context) async {
    bool handoff = _requireExitHandoff;
    var saving = false;
    var saved = false;
    String? saveError;
    final cubit = context.read<WorkspaceManagementCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => FormControllers(
        initialValues: [
          _weeklyHours > 0 ? '$_weeklyHours' : '',
          _durationWeeks > 0 ? '$_durationWeeks' : '',
        ],
        builder: (context, controllers) {
          final hoursCtrl = controllers[0];
          final weeksCtrl = controllers[1];
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              final semantic = ctx.appColors;
              final colors = Theme.of(ctx).colorScheme;
              return PopScope(
                canPop: !saving,
                child: WorkspaceBottomSheet(
                  title: _t(
                    'Edit Commitment & Timeline',
                    'تعديل الالتزام والجدول الزمني',
                  ),
                  subtitle: _t(
                    'Set expected weekly pace, duration, and exit requirements.',
                    'حدد الوتيرة الأسبوعية والمدة ومتطلبات تسليم المهام.',
                  ),
                  canClose: !saving,
                  footer: Row(
                    children: [
                      Expanded(
                        child: WorkspaceSecondaryButton(
                          label: _t('Cancel', 'إلغاء'),
                          compact: true,
                          onPressed: saving ? null : () => Navigator.pop(ctx),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: WorkspacePrimaryButton(
                          label: _t('Save', 'حفظ'),
                          compact: true,
                          isLoading: saving,
                          onPressed: () async {
                            if (saving) return;
                            if (cubit.state.submitting) {
                              setSheetState(() {
                                saveError = _t(
                                  'Another project update is in progress. Try again shortly.',
                                  'هناك تحديث آخر للمشروع قيد التنفيذ. حاول مجدداً بعد قليل.',
                                );
                              });
                              return;
                            }
                            final h = int.tryParse(hoursCtrl.text.trim()) ?? 0;
                            final w = int.tryParse(weeksCtrl.text.trim()) ?? 0;
                            setSheetState(() {
                              saving = true;
                              saveError = null;
                            });
                            cubit.clearFeedback();
                            await cubit.updateProject(widget.project.id, {
                              'commitment.weeklyHours': h,
                              'commitment.durationWeeks': w,
                              'commitment.requireExitHandoff': handoff,
                            }, actorId: _userId);
                            if (!ctx.mounted) return;
                            if (cubit.state.error == null &&
                                cubit.state.successMessage != null) {
                              saved = true;
                              setState(() {
                                _weeklyHours = h;
                                _durationWeeks = w;
                                _requireExitHandoff = handoff;
                              });
                              cubit.clearFeedback();
                              Navigator.pop(ctx);
                            } else {
                              final message =
                                  cubit.state.error ??
                                  _t(
                                    'The update was not saved. Please try again.',
                                    'لم يتم حفظ التحديث. حاول مجدداً.',
                                  );
                              cubit.clearFeedback();
                              setSheetState(() {
                                saving = false;
                                saveError = message;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: hoursCtrl,
                        enabled: !saving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: _t('Weekly hours', 'الساعات الأسبوعية'),
                          prefixIcon: const Icon(Icons.schedule_rounded),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      TextField(
                        controller: weeksCtrl,
                        enabled: !saving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: _t('Duration (weeks)', 'المدة (بالأسابيع)'),
                          prefixIcon: const Icon(
                            Icons.calendar_view_week_rounded,
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Material(
                        color: semantic.card,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          side: BorderSide(color: semantic.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 4.h,
                          ),
                          title: Text(
                            _t(
                              'Require exit handoff',
                              'اشتراط تسليم المهام عند المغادرة',
                            ),
                            style: WorkspaceTokens.cardTitleStyle(
                              context: ctx,
                              fontSize: 13.5.sp,
                            ),
                          ),
                          subtitle: Text(
                            _t(
                              'Members must document progress before leaving.',
                              'يجب توثيق التقدم قبل مغادرة المشروع.',
                            ),
                            style: WorkspaceTokens.captionStyle(
                              context: ctx,
                              fontSize: 11.5.sp,
                            ),
                          ),
                          value: handoff,
                          activeTrackColor: colors.primary,
                          onChanged: saving
                              ? null
                              : (v) => setSheetState(() => handoff = v),
                        ),
                      ),
                      if (saveError != null) ...[
                        SizedBox(height: 12.h),
                        _SheetErrorBanner(message: saveError!),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
    if (saved && mounted) {
      AppToast.showToast(
        context: this.context,
        title: _t('Project updated', 'تم تحديث المشروع'),
        description: _t(
          'Commitment settings were saved.',
          'تم حفظ إعدادات الالتزام.',
        ),
        type: ToastificationType.success,
      );
    }
  }

  Future<void> _openRecruitmentEditor(BuildContext context) async {
    String recStatus = _recruitmentStatus;
    DateTime? opensAt = _recruitmentOpensAt;
    DateTime? deadline = _recruitmentDeadline;
    bool friendInvites = _allowFriendInvites;
    var saving = false;
    var datePickerOpen = false;
    var saved = false;
    String? saveError;
    final cubit = context.read<WorkspaceManagementCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final semantic = ctx.appColors;
          final colors = Theme.of(ctx).colorScheme;
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          Widget buildDateCard({
            required String title,
            required DateTime? value,
            required IconData icon,
            required String clearTooltip,
            required String setTooltip,
            required VoidCallback onClear,
            required VoidCallback onPick,
          }) {
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: semantic.card,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: semantic.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(
                        alpha: isDark ? 0.20 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(icon, size: 18.sp, color: colors.primary),
                  ),
                  SizedBox(width: 11.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: WorkspaceTokens.cardTitleStyle(
                            context: ctx,
                            fontSize: 13.sp,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          _fmtLocal(value),
                          style: WorkspaceTokens.captionStyle(
                            context: ctx,
                            fontSize: 11.5.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (value != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: clearTooltip,
                      onPressed: saving || datePickerOpen ? null : onClear,
                      icon: Icon(
                        Icons.clear_rounded,
                        size: 18,
                        color: semantic.textSecondary,
                      ),
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: setTooltip,
                    onPressed: saving || datePickerOpen ? null : onPick,
                    icon: Icon(
                      Icons.edit_calendar_outlined,
                      size: 19,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            );
          }

          return PopScope(
            canPop: !saving,
            child: WorkspaceBottomSheet(
              title: _t('Edit Recruitment Settings', 'تعديل إعدادات التقديم'),
              subtitle: _t(
                'Control visibility window and friend invitations.',
                'تحكم في نافذة التقديم ودعوات الأصدقاء.',
              ),
              canClose: !saving,
              footer: Row(
                children: [
                  Expanded(
                    child: WorkspaceSecondaryButton(
                      label: _t('Cancel', 'إلغاء'),
                      compact: true,
                      onPressed: saving ? null : () => Navigator.pop(ctx),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: WorkspacePrimaryButton(
                      label: _t('Save', 'حفظ'),
                      compact: true,
                      isLoading: saving,
                      onPressed: () async {
                        if (saving) return;
                        setSheetState(() {
                          saving = true;
                          saveError = null;
                        });
                        if (cubit.state.submitting) {
                          setSheetState(() {
                            saving = false;
                            saveError = _t(
                              'Another project update is in progress. Try again shortly.',
                              'هناك تحديث آخر للمشروع قيد التنفيذ. حاول مجدداً بعد قليل.',
                            );
                          });
                          return;
                        }
                        final issue = validateRecruitmentEdit(
                          projectStatus: _status,
                          previousStatus: _recruitmentStatus,
                          nextStatus: recStatus,
                          now: DateTime.now().toUtc(),
                          opensAt: opensAt,
                          deadline: deadline,
                          previousDeadline: _recruitmentDeadline,
                          availableSeats: widget.project.requiredRoles.values
                              .fold<int>(
                                0,
                                (total, role) =>
                                    total +
                                    (role.openSeats > 0 ? role.openSeats : 0),
                              ),
                        );
                        if (issue != null) {
                          final message = switch (issue) {
                            RecruitmentEditIssue.terminalProject => _t(
                              'Completed or inactive projects cannot reopen recruitment.',
                              'لا يمكن إعادة فتح التقديم في مشروع مكتمل أو غير نشط.',
                            ),
                            RecruitmentEditIssue.invalidWindow => _t(
                              'Opening date must be before deadline.',
                              'يجب أن يسبق تاريخ البدء موعد الإغلاق.',
                            ),
                            RecruitmentEditIssue.deadlineRequired => _t(
                              'Choose a closing deadline before reopening.',
                              'حدد موعداً للإغلاق قبل إعادة فتح التقديم.',
                            ),
                            RecruitmentEditIssue.deadlinePassed => _t(
                              'Choose a future closing deadline.',
                              'اختر موعد إغلاق في المستقبل.',
                            ),
                            RecruitmentEditIssue.noSeats => _t(
                              'At least one role must have an available seat.',
                              'يجب أن يتوفر مقعد واحد على الأقل في أحد الأدوار.',
                            ),
                          };
                          setSheetState(() {
                            saving = false;
                            saveError = message;
                          });
                          return;
                        }
                        final confirmed =
                            await WorkspaceConfirmationDialog.show(
                              ctx,
                              title: _t(
                                'Save recruitment settings?',
                                'حفظ إعدادات التقديم؟',
                              ),
                              message: _t(
                                'The new schedule and status will apply to project applications.',
                                'سيُطبق الجدول والحالة الجديدان على طلبات المشروع.',
                              ),
                              confirmLabel: _t('Save changes', 'حفظ التغييرات'),
                              cancelLabel: _t('Cancel', 'إلغاء'),
                              icon: Icons.event_available_outlined,
                            );
                        if (!ctx.mounted) return;
                        if (!confirmed) {
                          setSheetState(() => saving = false);
                          return;
                        }
                        cubit.clearFeedback();
                        await cubit.updateProject(widget.project.id, {
                          'recruitmentStatus': recStatus,
                          'recruitmentOpensAt': opensAt != null
                              ? Timestamp.fromDate(opensAt!.toUtc())
                              : null,
                          'recruitmentDeadline': deadline != null
                              ? Timestamp.fromDate(deadline!.toUtc())
                              : null,
                          'allowFriendInvites': friendInvites,
                        }, actorId: _userId);
                        if (!ctx.mounted) return;
                        if (cubit.state.error == null &&
                            cubit.state.successMessage != null) {
                          saved = true;
                          if (mounted) {
                            setState(() {
                              _recruitmentStatus = recStatus;
                              _acceptingApplications =
                                  recStatus == 'open' ||
                                  recStatus == 'reopened';
                              _recruitmentOpensAt = opensAt;
                              _recruitmentDeadline = deadline;
                              _allowFriendInvites = friendInvites;
                            });
                          }
                          cubit.clearFeedback();
                          Navigator.pop(ctx);
                        } else {
                          final message =
                              cubit.state.error ??
                              _t(
                                'The update was not saved. Please try again.',
                                'لم يتم حفظ التحديث. حاول مجدداً.',
                              );
                          cubit.clearFeedback();
                          setSheetState(() {
                            saving = false;
                            saveError = message;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t('Availability status', 'حالة الإتاحة'),
                    style: WorkspaceTokens.captionStyle(
                      context: ctx,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      _SelectableStatusChip(
                        label: _t('Open', 'مفتوح'),
                        color: semantic.success,
                        selected:
                            recStatus == 'open' || recStatus == 'reopened',
                        onTap: saving
                            ? null
                            : () => setSheetState(() => recStatus = 'open'),
                      ),
                      _SelectableStatusChip(
                        label: _t('Paused', 'متوقف مؤقتاً'),
                        color: semantic.warning,
                        selected: recStatus == 'paused',
                        onTap: saving
                            ? null
                            : () => setSheetState(() => recStatus = 'paused'),
                      ),
                      _SelectableStatusChip(
                        label: _t('Closed', 'مغلق'),
                        color: semantic.error,
                        selected: recStatus == 'closed',
                        onTap: saving
                            ? null
                            : () => setSheetState(() => recStatus = 'closed'),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  buildDateCard(
                    title: _t(
                      'Opening date (local)',
                      'تاريخ بدء التقديم (محلي)',
                    ),
                    value: opensAt,
                    icon: Icons.calendar_today_outlined,
                    clearTooltip: _t('Clear opening date', 'إزالة تاريخ البدء'),
                    setTooltip: _t('Set opening date', 'تحديد تاريخ البدء'),
                    onClear: () => setSheetState(() => opensAt = null),
                    onPick: () async {
                      setSheetState(() => datePickerOpen = true);
                      final d = await pickLocalDateTime(ctx, initial: opensAt);
                      if (!ctx.mounted) return;
                      setSheetState(() {
                        if (d != null) opensAt = d;
                        datePickerOpen = false;
                      });
                    },
                  ),
                  SizedBox(height: 10.h),
                  buildDateCard(
                    title: _t(
                      'Closing deadline (local)',
                      'موعد إغلاق التقديم (محلي)',
                    ),
                    value: deadline,
                    icon: Icons.event_busy_outlined,
                    clearTooltip: _t(
                      'Clear closing deadline',
                      'إزالة موعد الإغلاق',
                    ),
                    setTooltip: _t(
                      'Set closing deadline',
                      'تحديد موعد الإغلاق',
                    ),
                    onClear: () => setSheetState(() => deadline = null),
                    onPick: () async {
                      setSheetState(() => datePickerOpen = true);
                      final d = await pickLocalDateTime(
                        ctx,
                        initial:
                            deadline ??
                            DateTime.now().add(const Duration(days: 7)),
                      );
                      if (!ctx.mounted) return;
                      setSheetState(() {
                        if (d != null) deadline = d;
                        datePickerOpen = false;
                      });
                    },
                  ),
                  SizedBox(height: 12.h),
                  Material(
                    color: semantic.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      side: BorderSide(color: semantic.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 2.h,
                      ),
                      title: Text(
                        _t(
                          'Allow friend invitations',
                          'السماح بدعوات الأصدقاء',
                        ),
                        style: WorkspaceTokens.cardTitleStyle(
                          context: ctx,
                          fontSize: 13.5.sp,
                        ),
                      ),
                      subtitle: Text(
                        _t(
                          'Direct invites remain available even when closed.',
                          'تظل الدعوات المباشرة متاحة حتى عند الإغلاق.',
                        ),
                        style: WorkspaceTokens.captionStyle(
                          context: ctx,
                          fontSize: 11.5.sp,
                        ),
                      ),
                      value: friendInvites,
                      activeTrackColor: colors.primary,
                      onChanged: saving
                          ? null
                          : (v) => setSheetState(() => friendInvites = v),
                    ),
                  ),
                  if (saveError != null) ...[
                    SizedBox(height: 12.h),
                    _SheetErrorBanner(message: saveError!),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved && mounted) {
      AppToast.showToast(
        context: this.context,
        title: _t('Project updated', 'تم تحديث المشروع'),
        description: _t(
          'Recruitment settings were saved.',
          'تم حفظ إعدادات التقديم.',
        ),
        type: ToastificationType.success,
      );
    }
  }

  void _openTeamManagement(BuildContext context) {
    final cubit = context.read<WorkspaceManagementCubit>();
    final overview = context.read<WorkspaceOverviewCubit?>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _withLiveProject(
            overview,
            (project) =>
                BlocBuilder<WorkspaceManagementCubit, WorkspaceManagementState>(
                  builder: (context, management) => TeamnaHomeBackground(
                    child: Scaffold(
                      backgroundColor: Colors.transparent,
                      appBar: AppBar(
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        title: Text(
                          _t('Team & Roles', 'الفريق والأدوار'),
                          style: WorkspaceTokens.headingStyle(
                            context: context,
                            fontSize: 18.sp,
                          ),
                        ),
                      ),
                      body: SingleChildScrollView(
                        padding: EdgeInsets.all(AppDesign.padding),
                        child: WorkspaceTeamRolesSection(
                          project: project,
                          members: management.members,
                          applications: management.applications,
                          canEditStructure: _mayManageRoles,
                          actorId: _userId,
                        ),
                      ),
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _withLiveProject(
    WorkspaceOverviewCubit? overview,
    Widget Function(ProjectWorkspaceModel) builder,
  ) {
    if (overview == null) return builder(_currentModel);
    return BlocBuilder<WorkspaceOverviewCubit, WorkspaceOverviewState>(
      bloc: overview,
      builder: (context, state) => builder(
        state is WorkspaceOverviewLoaded
            ? state.summary.project
            : _currentModel,
      ),
    );
  }

  void _openLeadershipManagement(BuildContext context) {
    final cubit = context.read<WorkspaceManagementCubit>();
    final overview = context.read<WorkspaceOverviewCubit?>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _withLiveProject(
            overview,
            (project) => TeamnaHomeBackground(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: Text(
                    _t('Co-leader permissions', 'صلاحيات القادة المشاركين'),
                  ),
                ),
                body: WorkspaceTeam(project: project, currentUserId: _userId),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openStatusEditor(BuildContext context) async {
    final cubit = context.read<WorkspaceManagementCubit>();
    String selected = _status;
    var saving = false;
    var saved = false;
    String? saveError;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final statusDescription = switch (selected) {
            'draft' => _t(
              'Only you and invited members can see this workspace.',
              'يمكنك أنت والأعضاء المدعوون فقط رؤية مساحة العمل.',
            ),
            'published' => _t(
              'Discoverable on Teamna according to your recruitment window.',
              'ظاهر في الاستكشاف وفق نافذة التقديم المحددة.',
            ),
            'active' => _t(
              'Team execution is underway with active tracking.',
              'التنفيذ جارٍ مع تتبع المهام والتقدم.',
            ),
            'completed' => _t(
              'Marks the project finished and closes public recruitment.',
              'يعيّن المشروع كمكتمل ويغلق التقديم العام.',
            ),
            _ => '',
          };
          return PopScope(
            canPop: !saving,
            child: WorkspaceBottomSheet(
              title: _t('Change Project Status', 'تغيير حالة المشروع'),
              subtitle: _t(
                'Choose how this project appears across Teamna.',
                'اختر كيفية ظهور هذا المشروع في تمنا.',
              ),
              canClose: !saving,
              footer: Row(
                children: [
                  Expanded(
                    child: WorkspaceSecondaryButton(
                      label: _t('Cancel', 'إلغاء'),
                      compact: true,
                      onPressed: saving ? null : () => Navigator.pop(ctx),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: WorkspacePrimaryButton(
                      label: _t('Save', 'حفظ'),
                      compact: true,
                      isLoading: saving,
                      onPressed: () async {
                        if (saving) return;
                        setSheetState(() {
                          saving = true;
                          saveError = null;
                        });
                        if (cubit.state.submitting) {
                          setSheetState(() {
                            saving = false;
                            saveError = _t(
                              'Another project update is in progress. Try again shortly.',
                              'هناك تحديث آخر للمشروع قيد التنفيذ. حاول مجدداً بعد قليل.',
                            );
                          });
                          return;
                        }
                        if (selected == 'completed' && _status != 'completed') {
                          final confirmed =
                              await WorkspaceConfirmationDialog.show(
                                ctx,
                                title: _t(
                                  'Complete project?',
                                  'إكمال المشروع؟',
                                ),
                                message: _t(
                                  'Recruitment will close. Existing project records will be preserved.',
                                  'سيُغلق التقديم مع الاحتفاظ بسجلات المشروع الحالية.',
                                ),
                                confirmLabel: _t(
                                  'Complete project',
                                  'إكمال المشروع',
                                ),
                                cancelLabel: _t('Cancel', 'إلغاء'),
                              );
                          if (!ctx.mounted) return;
                          if (!confirmed) {
                            setSheetState(() => saving = false);
                            return;
                          }
                        }
                        cubit.clearFeedback();
                        await cubit.updateProject(widget.project.id, {
                          'status': selected,
                          if (selected == 'completed')
                            'recruitmentStatus': 'closed',
                        }, actorId: _userId);
                        if (!ctx.mounted) return;
                        if (cubit.state.error == null &&
                            cubit.state.successMessage != null) {
                          saved = true;
                          if (mounted) {
                            setState(() {
                              _status = selected;
                              if (selected == 'completed') {
                                _recruitmentStatus = 'closed';
                                _acceptingApplications = false;
                              }
                            });
                          }
                          cubit.clearFeedback();
                          Navigator.pop(ctx);
                        } else {
                          final message =
                              cubit.state.error ??
                              _t(
                                'The update was not saved. Please try again.',
                                'لم يتم حفظ التحديث. حاول مجدداً.',
                              );
                          cubit.clearFeedback();
                          setSheetState(() {
                            saving = false;
                            saveError = message;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: ['draft', 'published', 'active', 'completed']
                        .map(
                          (s) => _SelectableStatusChip(
                            label: s.toUpperCase(),
                            color: _statusColor(ctx, s),
                            selected: selected == s,
                            onTap: saving
                                ? null
                                : () => setSheetState(() => selected = s),
                          ),
                        )
                        .toList(),
                  ),
                  if (statusDescription.isNotEmpty) ...[
                    SizedBox(height: 12.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: ctx.appColors.card,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: ctx.appColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16.sp,
                            color: _statusColor(ctx, selected),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              statusDescription,
                              style: WorkspaceTokens.captionStyle(
                                context: ctx,
                                fontSize: 12.sp,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (saveError != null) ...[
                    SizedBox(height: 12.h),
                    _SheetErrorBanner(message: saveError!),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved && mounted) {
      AppToast.showToast(
        context: this.context,
        title: _t('Project updated', 'تم تحديث المشروع'),
        description: _t('Project status was saved.', 'تم حفظ حالة المشروع.'),
        type: ToastificationType.success,
      );
    }
  }

  Future<void> _toggleArchiveProject() async {
    if (!_isPrimaryLeader || _archiveActionPending) return;
    setState(() => _archiveActionPending = true);
    final archiving = _status != 'archived';
    try {
      final confirmed = await WorkspaceConfirmationDialog.show(
        context,
        title: archiving
            ? _t('Archive Project?', 'أرشفة المشروع؟')
            : _t('Restore Project?', 'استعادة المشروع؟'),
        message: archiving
            ? _t(
                'Archiving hides the project from discovery while keeping workspace history intact.',
                'تخفي الأرشفة المشروع من الاستكشاف مع الاحتفاظ بسجل مساحة العمل.',
              )
            : _t(
                'Restoring sets the project status back to published.',
                'تعيد الاستعادة حالة المشروع إلى منشور.',
              ),
        confirmLabel: archiving
            ? _t('Archive Project', 'أرشفة المشروع')
            : _t('Restore Project', 'استعادة المشروع'),
        isDestructive: archiving,
        icon: Icons.archive_outlined,
      );
      if (!mounted || !confirmed) return;
      final nextStatus = archiving ? 'archived' : 'published';
      final cubit = context.read<WorkspaceManagementCubit>();
      if (cubit.state.submitting) {
        AppToast.showToast(
          context: context,
          title: _t('Update in progress', 'التحديث جارٍ'),
          description: _t(
            'Wait for the current project update to finish.',
            'انتظر حتى يكتمل تحديث المشروع الحالي.',
          ),
          type: ToastificationType.warning,
        );
        return;
      }
      cubit.clearFeedback();
      await cubit.updateProject(widget.project.id, {
        'status': nextStatus,
        if (archiving) 'recruitmentStatus': 'closed',
      }, actorId: _userId);
      if (!mounted) return;
      if (cubit.state.error != null || cubit.state.successMessage == null) {
        AppToast.showToast(
          context: context,
          title: _t('Project update failed', 'فشل تحديث المشروع'),
          description:
              cubit.state.error ??
              _t(
                'The project status was not saved. Please try again.',
                'لم يتم حفظ حالة المشروع. حاول مجدداً.',
              ),
          type: ToastificationType.error,
        );
        return;
      }
      setState(() {
        _status = nextStatus;
        if (archiving) _recruitmentStatus = 'closed';
        if (archiving) _acceptingApplications = false;
      });
      cubit.clearFeedback();
      AppToast.showToast(
        context: context,
        title: archiving
            ? _t('Project archived', 'تمت أرشفة المشروع')
            : _t('Project restored', 'تمت استعادة المشروع'),
        description: archiving
            ? _t(
                'Project history is preserved and recruitment is closed.',
                'تم الاحتفاظ بسجل المشروع وإغلاق التقديم.',
              )
            : _t(
                'The project is visible as a published project again.',
                'أصبح المشروع ظاهراً كمشروع منشور مجدداً.',
              ),
        type: ToastificationType.success,
      );
    } finally {
      if (mounted) setState(() => _archiveActionPending = false);
    }
  }
}

Color _statusColor(BuildContext context, String status) {
  final semantic = context.appColors;
  final colors = Theme.of(context).colorScheme;
  return switch (status.trim().toLowerCase()) {
    'published' || 'active' => semantic.success,
    'completed' => semantic.info,
    'draft' => semantic.warning,
    'archived' => semantic.mutedText,
    _ => colors.primary,
  };
}

class _OverviewHeaderCard extends StatelessWidget {
  const _OverviewHeaderCard({
    required this.projectName,
    required this.domain,
    required this.status,
    required this.statusColor,
    required this.description,
    required this.recruitmentLabel,
    required this.recruitmentColor,
    required this.membersCount,
    required this.rolesCount,
    required this.openSeats,
    required this.weeklyHours,
    required this.durationWeeks,
    this.coverImageUrl,
  });

  final String projectName;
  final String domain;
  final String status;
  final Color statusColor;
  final String description;
  final String recruitmentLabel;
  final Color recruitmentColor;
  final int membersCount;
  final int rolesCount;
  final int openSeats;
  final int weeklyHours;
  final int durationWeeks;
  final String? coverImageUrl;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return WorkspaceSurface(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(WorkspaceTokens.cardRadius - 1),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 118,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProjectCoverImage(
                    imageUrl: coverImageUrl,
                    domain: domain,
                    projectTitle: projectName,
                    fit: BoxFit.cover,
                    enablePreview: false,
                    overlayGradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.45, 1.0],
                      colors: [
                        const Color(0xFF170D30).withValues(alpha: 0.24),
                        const Color(0xFF170D30).withValues(alpha: 0.60),
                        const Color(0xFF120A26).withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    start: 16.w,
                    end: 16.w,
                    bottom: 14.h,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 5.h,
                          children: [
                            _GlassHeroPill(
                              label: status.toUpperCase(),
                              dotColor: statusColor,
                            ),
                            _GlassHeroPill(
                              label: recruitmentLabel,
                              dotColor: recruitmentColor,
                            ),
                            if (domain.trim().isNotEmpty)
                              _GlassHeroPill(
                                label: WorkspaceTokens.formatLabel(domain),
                              ),
                          ],
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          projectName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.headingStyle(
                            context: context,
                            color: Colors.white,
                            fontSize: 18.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (description.trim().isNotEmpty) ...[
                  Text(
                    description.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.bodyStyle(
                      context: context,
                      color: semantic.textSecondary,
                      fontSize: 12.5.sp,
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    _QuickFactChip(
                      icon: Icons.groups_outlined,
                      label: ar ? '$membersCount أعضاء' : '$membersCount members',
                      color: colors.primary,
                      isDark: isDark,
                    ),
                    _QuickFactChip(
                      icon: Icons.badge_outlined,
                      label: ar ? '$rolesCount أدوار' : '$rolesCount roles',
                      color: colors.primary,
                      isDark: isDark,
                    ),
                    _QuickFactChip(
                      icon: Icons.person_add_alt_1_outlined,
                      label: ar ? '$openSeats متاح' : '$openSeats open',
                      color: openSeats > 0
                          ? semantic.success
                          : semantic.mutedText,
                      isDark: isDark,
                    ),
                    if (weeklyHours > 0)
                      _QuickFactChip(
                        icon: Icons.schedule_rounded,
                        label: ar
                            ? '$weeklyHours س/أ'
                            : '${weeklyHours}h/week',
                        color: semantic.info,
                        isDark: isDark,
                      ),
                    if (durationWeeks > 0)
                      _QuickFactChip(
                        icon: Icons.calendar_view_week_rounded,
                        label: ar ? '$durationWeeks أسبوع' : '${durationWeeks}w',
                        color: semantic.info,
                        isDark: isDark,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassHeroPill extends StatelessWidget {
  const _GlassHeroPill({required this.label, this.dotColor});
  final String label;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.5.w, vertical: 3.5.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.36),
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6.w,
              height: 6.w,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 5.w),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: Colors.white,
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickFactChip extends StatelessWidget {
  const _QuickFactChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.5.w, vertical: 4.5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: semantic.textPrimary,
              fontSize: 10.5.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.children,
    this.icon,
  });

  final String title;
  final List<Widget> children;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantic = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: 4.w, bottom: 8.h),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16.sp, color: colors.primary),
                SizedBox(width: 7.w),
              ] else ...[
                Container(
                  width: 4.w,
                  height: 16.h,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(width: 8.w),
              ],
              Expanded(
                child: Text(
                  title,
                  style: WorkspaceTokens.sectionTitleStyle(
                    context: context,
                    color: semantic.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        WorkspaceSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 68.w,
                    endIndent: 16.w,
                    color: semantic.divider.withValues(alpha: 0.75),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsDestination extends StatelessWidget {
  const _SettingsDestination({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accentColor,
    this.trailingBadge,
    this.trailingBadgeColor,
    this.readOnly = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accentColor;
  final String? trailingBadge;
  final Color? trailingBadgeColor;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = accentColor ?? colors.primary;
    final badgeAccent = trailingBadgeColor ?? colors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          child: Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.11),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.30 : 0.16),
                  ),
                ),
                child: Icon(icon, color: accent, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 3.h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WorkspaceTokens.cardTitleStyle(
                            context: context,
                            color: readOnly
                                ? semantic.textSecondary
                                : semantic.textPrimary,
                            fontSize: 13.8.sp,
                          ),
                        ),
                        if (trailingBadge != null &&
                            trailingBadge!.trim().isNotEmpty)
                          _StatusPill(
                            label: trailingBadge!,
                            color: badgeAccent,
                          ),
                      ],
                    ),
                    SizedBox(height: 2.5.h),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6.w),
              if (onTap != null)
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14.sp,
                  color: semantic.mutedText,
                )
              else if (readOnly)
                Icon(
                  Icons.lock_outline_rounded,
                  size: 15.sp,
                  color: semantic.mutedText,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectableStatusChip extends StatelessWidget {
  const _SelectableStatusChip({
    required this.label,
    required this.color,
    required this.selected,
    this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        child: AnimatedContainer(
          duration: WorkspaceTokens.fastDuration,
          padding: EdgeInsets.symmetric(horizontal: 13.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: isDark ? 0.24 : 0.14)
                : semantic.card,
            borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
            border: Border.all(
              color: selected ? color : semantic.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7.w,
                height: 7.w,
                decoration: BoxDecoration(
                  color: selected ? color : semantic.mutedText,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 6.w),
              Text(
                label,
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  color: selected ? color : semantic.textPrimary,
                  fontSize: 12.sp,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetErrorBanner extends StatelessWidget {
  const _SheetErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: semantic.error.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: semantic.error.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 17.sp, color: semantic.error),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: semantic.error,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.5.w, vertical: 2.5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: WorkspaceTokens.captionStyle(
          context: context,
          color: color,
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
