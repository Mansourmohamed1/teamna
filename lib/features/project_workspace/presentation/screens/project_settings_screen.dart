import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_cover_upload_card.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_team_roles_section.dart';

class ProjectSettingsScreen extends StatefulWidget {
  const ProjectSettingsScreen({
    super.key,
    required this.project,
    required this.isLeader,
    required this.onOpenHandoffs,
    this.currentUserId,
    this.mediaUploadService,
    this.imagePickerOverride,
  });

  final ProjectWorkspaceModel project;
  final bool isLeader;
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
  late String _status =
      widget.project.status.isEmpty ? 'draft' : widget.project.status;
  late String _recruitmentStatus = widget.project.recruitmentStatus;
  late DateTime? _recruitmentOpensAt = widget.project.recruitmentOpensAt;
  late DateTime? _recruitmentDeadline = widget.project.recruitmentDeadline;
  late bool _allowFriendInvites = widget.project.allowFriendInvites;
  late int _weeklyHours = widget.project.commitment.weeklyHours;
  late int _durationWeeks = widget.project.commitment.durationWeeks;
  late bool _requireExitHandoff = widget.project.commitment.requireExitHandoff;
  late String? _coverImageUrl = widget.project.coverImageUrl;

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  bool get _isPrimaryLeader => widget.project.createdByUserId == _userId;

  @override
  void didUpdateWidget(covariant ProjectSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id) {
      _projectName = widget.project.projectName;
      _problemStatement = widget.project.problemStatement;
      _domainId = widget.project.domainId;
      _projectUrl = widget.project.projectUrl;
      _status =
          widget.project.status.isEmpty ? 'draft' : widget.project.status;
      _recruitmentStatus = widget.project.recruitmentStatus;
      _recruitmentOpensAt = widget.project.recruitmentOpensAt;
      _recruitmentDeadline = widget.project.recruitmentDeadline;
      _allowFriendInvites = widget.project.allowFriendInvites;
      _weeklyHours = widget.project.commitment.weeklyHours;
      _durationWeeks = widget.project.commitment.durationWeeks;
      _requireExitHandoff = widget.project.commitment.requireExitHandoff;
      _coverImageUrl = widget.project.coverImageUrl;
    }
  }

  ProjectWorkspaceModel get _currentModel => ProjectWorkspaceModel(
    id: widget.project.id,
    projectName: _projectName,
    projectUrl: _projectUrl,
    problemStatement: _problemStatement,
    domainId: _domainId,
    status: _status,
    recruitmentStatus: _recruitmentStatus,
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
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Project Settings',
          style: WorkspaceTokens.headingStyle(
            context: context,
            fontSize: 18.sp,
          ),
        ),
      ),
      body: BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
        listener: (context, state) {
          final msg = state.error ?? state.successMessage;
          if (msg != null) {
            AppToast.showToast(
              context: context,
              title: state.error != null ? 'Update failed' : 'Project updated',
              description: msg,
              type: state.error != null
                  ? ToastificationType.error
                  : ToastificationType.success,
            );
            context.read<WorkspaceManagementCubit>().clearFeedback();
          }
        },
        builder: (context, state) {
          final roles = widget.project.requiredRoles.values.toList();
          final openSeats = roles.fold<int>(
            0,
            (total, r) => total + (r.openSeats > 0 ? r.openSeats : 0),
          );
          final effectiveRecruitment = _currentModel.effectiveRecruitmentStateAt(
            DateTime.now().toUtc(),
          );
          final (recLabel, recColor) = switch (effectiveRecruitment) {
            EffectiveRecruitmentState.open => ('Open', AppColors.greenColor),
            EffectiveRecruitmentState.scheduled => (
              'Scheduled',
              AppColors.primaryColor,
            ),
            EffectiveRecruitmentState.paused => (
              'Paused',
              AppColors.orangeColor,
            ),
            EffectiveRecruitmentState.closed => ('Closed', AppColors.redColor),
          };

          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppDesign.padding,
              8.h,
              AppDesign.padding,
              36.h,
            ),
            children: [
              // A. Project Overview
              _OverviewHeaderCard(
                projectName: _projectName,
                domain: _domainId,
                status: _status,
                description: _problemStatement,
                coverImageUrl: _coverImageUrl,
              ),
              SizedBox(height: 14.h),

              // B. General Information
              _SettingsSectionCard(
                icon: Icons.info_outline_rounded,
                title: 'General Information',
                subtitle: 'Name, problem statement, domain, and URL',
                actionLabel: widget.isLeader ? 'Edit' : null,
                onAction: widget.isLeader
                    ? () => _openGeneralInfoEditor(context)
                    : null,
                children: [
                  _SummaryRow(label: 'Project name', value: _projectName),
                  _SummaryRow(
                    label: 'Domain',
                    value: _domainId.isEmpty ? 'Not set' : _domainId,
                  ),
                  _SummaryRow(
                    label: 'Description',
                    value: _problemStatement.isEmpty
                        ? 'No description added'
                        : _problemStatement,
                  ),
                  _SummaryRow(
                    label: 'Project URL',
                    value: _projectUrl.isEmpty ? 'Not set' : _projectUrl,
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // C. Project Appearance
              _SettingsSectionCard(
                icon: Icons.image_outlined,
                title: 'Project Appearance',
                subtitle: 'Cover artwork displayed in Explore & Workspace',
                actionLabel: widget.isLeader ? 'Change Image' : null,
                onAction: widget.isLeader
                    ? () => _openAppearanceEditor(context)
                    : null,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: SizedBox(
                      height: 120.h,
                      width: double.infinity,
                      child: ProjectCoverImage(
                        imageUrl: _coverImageUrl,
                        domain: _domainId,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // D. Commitment & Timeline
              _SettingsSectionCard(
                icon: Icons.schedule_rounded,
                title: 'Commitment & Timeline',
                subtitle: 'Weekly hours, duration, and exit handoff policy',
                actionLabel: widget.isLeader ? 'Edit' : null,
                onAction: widget.isLeader
                    ? () => _openCommitmentEditor(context)
                    : null,
                children: [
                  _SummaryRow(
                    label: 'Weekly hours',
                    value: _weeklyHours > 0
                        ? '$_weeklyHours h / week'
                        : 'Flexible',
                  ),
                  _SummaryRow(
                    label: 'Duration',
                    value: _durationWeeks > 0
                        ? '$_durationWeeks weeks'
                        : 'Ongoing',
                  ),
                  _SummaryRow(
                    label: 'Exit handoff',
                    value: _requireExitHandoff ? 'Required' : 'Optional',
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // E. Recruitment Settings
              _SettingsSectionCard(
                icon: Icons.how_to_reg_outlined,
                title: 'Recruitment Settings',
                subtitle: 'Public applications & friend invitation policy',
                trailingBadge: _StatusPill(label: recLabel, color: recColor),
                actionLabel: widget.isLeader ? 'Edit' : null,
                onAction: widget.isLeader
                    ? () => _openRecruitmentEditor(context)
                    : null,
                children: [
                  _SummaryRow(
                    label: 'Public applications',
                    value: effectiveRecruitment == EffectiveRecruitmentState.open
                        ? 'Accepting applications'
                        : 'Not accepting ($recLabel)',
                  ),
                  _SummaryRow(
                    label: 'Opening date',
                    value: _fmtLocal(_recruitmentOpensAt),
                  ),
                  _SummaryRow(
                    label: 'Closing deadline',
                    value: _fmtLocal(_recruitmentDeadline),
                  ),
                  _SummaryRow(
                    label: 'Friend invitations',
                    value: _allowFriendInvites ? 'Allowed' : 'Disabled',
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // F. Team Structure
              _SettingsSectionCard(
                icon: Icons.groups_outlined,
                title: 'Team Structure',
                subtitle: 'Tracks, roles, and seat allocation',
                actionLabel: 'Manage Team',
                onAction: () => _openTeamManagement(context, state),
                children: [
                  _SummaryRow(
                    label: 'Tracks',
                    value: '${widget.project.selectedTrackIds.length}',
                  ),
                  _SummaryRow(label: 'Roles', value: '${roles.length}'),
                  _SummaryRow(
                    label: 'Members',
                    value: '${state.members.length}',
                  ),
                  _SummaryRow(
                    label: 'Available seats',
                    value: '$openSeats',
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // G. Project Status
              _SettingsSectionCard(
                icon: Icons.flag_outlined,
                title: 'Project Status',
                subtitle: 'Lifecycle state independent from recruitment',
                actionLabel: widget.isLeader ? 'Change Status' : null,
                onAction: widget.isLeader
                    ? () => _openStatusEditor(context)
                    : null,
                children: [
                  _SummaryRow(
                    label: 'Current lifecycle',
                    value: _status.toUpperCase(),
                  ),
                  if (_isPrimaryLeader)
                    Padding(
                      padding: EdgeInsets.only(top: 8.h),
                      child: OutlinedButton.icon(
                        onPressed:
                            state.submitting ? null : _toggleArchiveProject,
                        icon: Icon(
                          _status == 'archived'
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _status == 'archived'
                              ? 'Restore Project'
                              : 'Archive Project',
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmtLocal(DateTime? utc) {
    if (utc == null) return 'Not set';
    final l = utc.toLocal();
    final m = l.minute.toString().padLeft(2, '0');
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')} ${l.hour}:$m';
  }

  Future<void> _openGeneralInfoEditor(BuildContext context) async {
    final nameCtrl = TextEditingController(text: _projectName);
    final descCtrl = TextEditingController(text: _problemStatement);
    final domainCtrl = TextEditingController(text: _domainId);
    final urlCtrl = TextEditingController(text: _projectUrl);
    final cubit = context.read<WorkspaceManagementCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => BlocBuilder<WorkspaceManagementCubit, WorkspaceManagementState>(
        bloc: cubit,
        builder: (ctx, state) => Padding(
          padding: EdgeInsets.fromLTRB(
            16.w,
            16.h,
            16.w,
            MediaQuery.of(ctx).viewInsets.bottom + 16.h,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit General Information',
                  style: WorkspaceTokens.headingStyle(
                    context: ctx,
                    fontSize: 17.sp,
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Project name *',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 10.h),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Problem statement / description',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 10.h),
                TextField(
                  controller: domainCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Domain',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 10.h),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Project URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            state.submitting ? null : () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: WorkspacePrimaryButton(
                        label: 'Save',
                        isLoading: state.submitting,
                        onPressed: () async {
                          if (state.submitting) return;
                          final cleanName = nameCtrl.text.trim();
                          if (cleanName.isEmpty) {
                            AppToast.showToast(
                              context: ctx,
                              title: 'Action needed',
                              description: 'Project name is required.',
                              type: ToastificationType.warning,
                            );
                            return;
                          }
                          final rawUrl = urlCtrl.text.trim();
                          if (rawUrl.isNotEmpty &&
                              ExternalLinkService.normalizeAndValidate(
                                    rawUrl,
                                  ) ==
                                  null) {
                            AppToast.showToast(
                              context: ctx,
                              title: 'Invalid URL',
                              description:
                                  'Please enter a valid http/https URL.',
                              type: ToastificationType.warning,
                            );
                            return;
                          }
                          await cubit.updateProject(
                            widget.project.id,
                            {
                              'projectName': cleanName,
                              'problemStatement': descCtrl.text.trim(),
                              'domainId': domainCtrl.text.trim(),
                              'projectUrl': rawUrl,
                            },
                            actorId: _userId,
                          );
                          if (cubit.state.error == null && mounted) {
                            setState(() {
                              _projectName = cleanName;
                              _problemStatement = descCtrl.text.trim();
                              _domainId = domainCtrl.text.trim();
                              _projectUrl = rawUrl;
                            });
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    descCtrl.dispose();
    domainCtrl.dispose();
    urlCtrl.dispose();
  }

  Future<void> _openAppearanceEditor(BuildContext context) async {
    String? localPath;
    bool removeCover = false;
    bool uploading = false;
    double? progress;
    final cubit = context.read<WorkspaceManagementCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Update Project Cover',
                style: WorkspaceTokens.headingStyle(
                  context: ctx,
                  fontSize: 17.sp,
                ),
              ),
              SizedBox(height: 12.h),
              ProjectCoverUploadCard(
                domain: _domainId,
                projectName: _projectName,
                remoteImageUrl: _coverImageUrl,
                localImagePath: localPath,
                removeCoverImage: removeCover,
                uploadProgress: progress,
                isBusy: uploading || cubit.state.submitting,
                imagePickerOverride: widget.imagePickerOverride,
                onImageSelected: (path) => setSheetState(() {
                  localPath = path;
                  removeCover = false;
                }),
                onRemoveImage: () => setSheetState(() {
                  localPath = null;
                  removeCover = true;
                }),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          uploading ? null : () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: WorkspacePrimaryButton(
                      label: 'Save Cover',
                      isLoading: uploading || cubit.state.submitting,
                      onPressed: () async {
                        if (uploading || cubit.state.submitting) return;
                        String? uploadedUrl;
                        if (localPath != null && localPath!.trim().isNotEmpty) {
                          final uploadService =
                              widget.mediaUploadService ??
                              (sl.isRegistered<MediaUploadService>()
                                  ? sl<MediaUploadService>()
                                  : null);
                          if (uploadService == null) {
                            AppToast.showToast(
                              context: ctx,
                              title: 'Upload unavailable',
                              description:
                                  'Media upload service is not configured.',
                              type: ToastificationType.error,
                            );
                            return;
                          }
                          setSheetState(() {
                            uploading = true;
                            progress = 0;
                          });
                          try {
                            uploadedUrl = await uploadService.uploadFile(
                              file: File(localPath!),
                              fileType: UploadFileType.image,
                              folder: 't2mna/project_covers',
                              onProgress: (p) {
                                if (ctx.mounted) {
                                  setSheetState(() => progress = p);
                                }
                              },
                            );
                          } catch (e) {
                            if (ctx.mounted) {
                              setSheetState(() {
                                uploading = false;
                                progress = null;
                              });
                              AppToast.showToast(
                                context: ctx,
                                title: 'Cover upload failed',
                                description: e
                                    .toString()
                                    .replaceFirst('Exception: ', ''),
                                type: ToastificationType.error,
                              );
                            }
                            return;
                          }
                        }

                        if (uploadedUrl == null && !removeCover) {
                          if (ctx.mounted) Navigator.pop(ctx);
                          return;
                        }

                        await cubit.updateProject(
                          widget.project.id,
                          removeCover && uploadedUrl == null
                              ? {
                                  'coverImage': FieldValue.delete(),
                                  'projectImage': FieldValue.delete(),
                                  'imageUrl': FieldValue.delete(),
                                }
                              : {'coverImage': uploadedUrl},
                          actorId: _userId,
                        );
                        if (cubit.state.error == null && mounted) {
                          setState(() {
                            _coverImageUrl = uploadedUrl;
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCommitmentEditor(BuildContext context) async {
    final hoursCtrl = TextEditingController(
      text: _weeklyHours > 0 ? '$_weeklyHours' : '',
    );
    final weeksCtrl = TextEditingController(
      text: _durationWeeks > 0 ? '$_durationWeeks' : '',
    );
    bool handoff = _requireExitHandoff;
    final cubit = context.read<WorkspaceManagementCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16.w,
            16.h,
            16.w,
            MediaQuery.of(ctx).viewInsets.bottom + 16.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Edit Commitment & Timeline',
                style: WorkspaceTokens.headingStyle(
                  context: ctx,
                  fontSize: 17.sp,
                ),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: hoursCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Weekly hours',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 10.h),
              TextField(
                controller: weeksCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (weeks)',
                  border: OutlineInputBorder(),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Require exit handoff'),
                value: handoff,
                activeTrackColor: AppColors.primaryColor,
                onChanged: (v) => setSheetState(() => handoff = v),
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: WorkspacePrimaryButton(
                      label: 'Save',
                      isLoading: cubit.state.submitting,
                      onPressed: () async {
                        final h = int.tryParse(hoursCtrl.text.trim()) ?? 0;
                        final w = int.tryParse(weeksCtrl.text.trim()) ?? 0;
                        await cubit.updateProject(
                          widget.project.id,
                          {
                            'commitment.weeklyHours': h,
                            'commitment.durationWeeks': w,
                            'commitment.requireExitHandoff': handoff,
                          },
                          actorId: _userId,
                        );
                        if (cubit.state.error == null && mounted) {
                          setState(() {
                            _weeklyHours = h;
                            _durationWeeks = w;
                            _requireExitHandoff = handoff;
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    hoursCtrl.dispose();
    weeksCtrl.dispose();
  }

  Future<void> _openRecruitmentEditor(BuildContext context) async {
    String recStatus = _recruitmentStatus;
    DateTime? opensAt = _recruitmentOpensAt;
    DateTime? deadline = _recruitmentDeadline;
    bool friendInvites = _allowFriendInvites;
    final cubit = context.read<WorkspaceManagementCubit>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 20.h),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit Recruitment Settings',
                  style: WorkspaceTokens.headingStyle(
                    context: ctx,
                    fontSize: 17.sp,
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 8.w,
                  children: [
                    ChoiceChip(
                      label: const Text('Open'),
                      selected: recStatus == 'open' || recStatus == 'reopened',
                      onSelected: (_) =>
                          setSheetState(() => recStatus = 'open'),
                    ),
                    ChoiceChip(
                      label: const Text('Paused'),
                      selected: recStatus == 'paused',
                      onSelected: (_) =>
                          setSheetState(() => recStatus = 'paused'),
                    ),
                    ChoiceChip(
                      label: const Text('Closed'),
                      selected: recStatus == 'closed',
                      onSelected: (_) =>
                          setSheetState(() => recStatus = 'closed'),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Opening date (local)'),
                  subtitle: Text(_fmtLocal(opensAt)),
                  trailing: IconButton(
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    onPressed: () async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: opensAt?.toLocal() ?? now,
                        firstDate: now.subtract(const Duration(days: 1)),
                        lastDate: now.add(const Duration(days: 365 * 2)),
                      );
                      if (d != null) {
                        setSheetState(() => opensAt = d.toUtc());
                      }
                    },
                  ),
                ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Closing deadline (local)'),
                  subtitle: Text(_fmtLocal(deadline)),
                  trailing: IconButton(
                    icon: const Icon(Icons.event_busy_outlined, size: 18),
                    onPressed: () async {
                      final now = DateTime.now();
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate:
                            deadline?.toLocal() ??
                            now.add(const Duration(days: 7)),
                        firstDate: now.subtract(const Duration(days: 1)),
                        lastDate: now.add(const Duration(days: 365 * 2)),
                      );
                      if (d != null) {
                        setSheetState(() => deadline = d.toUtc());
                      }
                    },
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow friend invitations'),
                  value: friendInvites,
                  activeTrackColor: AppColors.primaryColor,
                  onChanged: (v) => setSheetState(() => friendInvites = v),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: WorkspacePrimaryButton(
                        label: 'Save',
                        isLoading: cubit.state.submitting,
                        onPressed: () async {
                          if (opensAt != null &&
                              deadline != null &&
                              !opensAt!.isBefore(deadline!)) {
                            AppToast.showToast(
                              context: ctx,
                              title: 'Invalid schedule',
                              description:
                                  'Opening date must be before deadline.',
                              type: ToastificationType.warning,
                            );
                            return;
                          }
                          await cubit.updateProject(
                            widget.project.id,
                            {
                              'recruitmentStatus': recStatus,
                              'recruitmentOpensAt': opensAt != null
                                  ? Timestamp.fromDate(opensAt!.toUtc())
                                  : null,
                              'recruitmentDeadline': deadline != null
                                  ? Timestamp.fromDate(deadline!.toUtc())
                                  : null,
                              'allowFriendInvites': friendInvites,
                            },
                            actorId: _userId,
                          );
                          if (cubit.state.error == null && mounted) {
                            setState(() {
                              _recruitmentStatus = recStatus;
                              _recruitmentOpensAt = opensAt;
                              _recruitmentDeadline = deadline;
                              _allowFriendInvites = friendInvites;
                            });
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTeamManagement(
    BuildContext context,
    WorkspaceManagementState state,
  ) {
    final cubit = context.read<WorkspaceManagementCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: Scaffold(
            appBar: AppBar(title: const Text('Team & Roles')),
            body: SingleChildScrollView(
              padding: EdgeInsets.all(AppDesign.padding),
              child: WorkspaceTeamRolesSection(
                project: _currentModel,
                members: state.members,
                canEditStructure: widget.isLeader,
                actorId: _userId,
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
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Change Project Status',
                style: WorkspaceTokens.headingStyle(
                  context: ctx,
                  fontSize: 17.sp,
                ),
              ),
              SizedBox(height: 12.h),
              Wrap(
                spacing: 8.w,
                children: ['draft', 'published', 'active', 'completed']
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s.toUpperCase()),
                        selected: selected == s,
                        onSelected: (_) => setSheetState(() => selected = s),
                      ),
                    )
                    .toList(),
              ),
              SizedBox(height: 16.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: WorkspacePrimaryButton(
                      label: 'Save',
                      isLoading: cubit.state.submitting,
                      onPressed: () async {
                        await cubit.updateProject(
                          widget.project.id,
                          {'status': selected},
                          actorId: _userId,
                        );
                        if (cubit.state.error == null && mounted) {
                          setState(() => _status = selected);
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleArchiveProject() async {
    if (!_isPrimaryLeader) return;
    final archiving = _status != 'archived';
    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: archiving ? 'Archive Project?' : 'Restore Project?',
      message: archiving
          ? 'Archiving hides the project from discovery while keeping workspace history intact.'
          : 'Restoring sets the project status back to published.',
      confirmLabel: archiving ? 'Archive Project' : 'Restore Project',
      isDestructive: archiving,
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    final nextStatus = archiving ? 'archived' : 'published';
    final cubit = context.read<WorkspaceManagementCubit>();
    await cubit.updateProject(
      widget.project.id,
      {'status': nextStatus},
      actorId: _userId,
    );
    if (mounted && cubit.state.error == null) {
      setState(() => _status = nextStatus);
    }
  }
}

class _OverviewHeaderCard extends StatelessWidget {
  const _OverviewHeaderCard({
    required this.projectName,
    required this.domain,
    required this.status,
    required this.description,
    this.coverImageUrl,
  });

  final String projectName;
  final String domain;
  final String status;
  final String description;
  final String? coverImageUrl;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: SizedBox(
              width: 68.w,
              height: 68.w,
              child: ProjectCoverImage(
                imageUrl: coverImageUrl,
                domain: domain,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  projectName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.headingStyle(
                    context: context,
                    fontSize: 16.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Wrap(
                  spacing: 6.w,
                  children: [
                    _StatusPill(
                      label: status.toUpperCase(),
                      color: AppColors.primaryColor,
                    ),
                    if (domain.isNotEmpty)
                      _StatusPill(
                        label: domain,
                        color: AppColors.orangeColor,
                      ),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
    this.actionLabel,
    this.onAction,
    this.trailingBadge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailingBadge;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18.r, color: AppColors.primaryColor),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: WorkspaceTokens.cardTitleStyle(
                        context: context,
                        fontSize: 14.5.sp,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: WorkspaceTokens.captionStyle(
                        context: context,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingBadge != null) ...[
                trailingBadge!,
                SizedBox(width: 6.w),
              ],
              if (actionLabel != null && onAction != null)
                TextButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          ...children,
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120.w,
            child: Text(
              label,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 11.5.sp,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: WorkspaceTokens.cardTitleStyle(
                context: context,
                fontSize: 12.sp,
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
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        label,
        style: WorkspaceTokens.captionStyle(
          context: context,
          fontSize: 10.5.sp,
        ).copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
