import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class ProjectSettingsScreen extends StatefulWidget {
  const ProjectSettingsScreen({
    super.key,
    required this.project,
    required this.isLeader,
    required this.onOpenHandoffs,
    this.currentUserId,
  });

  final ProjectWorkspaceModel project;
  final bool isLeader;
  final VoidCallback onOpenHandoffs;
  final String? currentUserId;

  @override
  State<ProjectSettingsScreen> createState() => _ProjectSettingsScreenState();
}

class _ProjectSettingsScreenState extends State<ProjectSettingsScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.project.projectName,
  );
  late final TextEditingController _statement = TextEditingController(
    text: widget.project.problemStatement,
  );
  late final TextEditingController _domain = TextEditingController(
    text: widget.project.domainId,
  );
  late final TextEditingController _url = TextEditingController(
    text: widget.project.projectUrl,
  );
  late final TextEditingController _techInput = TextEditingController();
  late final TextEditingController _weeklyHours = TextEditingController(
    text: widget.project.commitment.weeklyHours > 0
        ? '${widget.project.commitment.weeklyHours}'
        : '',
  );
  late final TextEditingController _durationWeeks = TextEditingController(
    text: widget.project.commitment.durationWeeks > 0
        ? '${widget.project.commitment.durationWeeks}'
        : '',
  );

  late String _status = widget.project.status.isEmpty
      ? 'draft'
      : widget.project.status;
  late bool _requireExitHandoff = widget.project.commitment.requireExitHandoff;
  late List<String> _techStack = List<String>.from(widget.project.techStack);

  String get _userId =>
      widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  bool get _isPrimaryLeader => widget.project.createdByUserId == _userId;

  @override
  void didUpdateWidget(covariant ProjectSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id) {
      _name.text = widget.project.projectName;
      _statement.text = widget.project.problemStatement;
      _domain.text = widget.project.domainId;
      _url.text = widget.project.projectUrl;
      _weeklyHours.text = widget.project.commitment.weeklyHours > 0
          ? '${widget.project.commitment.weeklyHours}'
          : '';
      _durationWeeks.text = widget.project.commitment.durationWeeks > 0
          ? '${widget.project.commitment.durationWeeks}'
          : '';
      _status = widget.project.status.isEmpty ? 'draft' : widget.project.status;
      _requireExitHandoff = widget.project.commitment.requireExitHandoff;
      _techStack = List<String>.from(widget.project.techStack);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _statement.dispose();
    _domain.dispose();
    _url.dispose();
    _techInput.dispose();
    _weeklyHours.dispose();
    _durationWeeks.dispose();
    super.dispose();
  }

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
          final primaryLeader = state.members
              .cast<ProjectMemberProfile?>()
              .firstWhere(
                (m) => m?.userId == widget.project.createdByUserId,
                orElse: () => null,
              );
          final coLeaders = state.members
              .where(
                (m) =>
                    m.isCoLeader && m.userId != widget.project.createdByUserId,
              )
              .toList();

          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppDesign.padding,
              8.h,
              AppDesign.padding,
              36.h,
            ),
            children: [
              _SettingsHero(
                project: widget.project,
                status: _status,
                isLeader: widget.isLeader,
              ),
              SizedBox(height: 16.h),
              if (widget.isLeader)
                _LeaderGeneralSection(
                  name: _name,
                  statement: _statement,
                  domain: _domain,
                  url: _url,
                  status: _status,
                  isPrimaryLeader: _isPrimaryLeader,
                  techStack: _techStack,
                  techInput: _techInput,
                  onStatusChanged: (val) => setState(() => _status = val),
                  onAddTech: _addTech,
                  onRemoveTech: (tag) => setState(() => _techStack.remove(tag)),
                )
              else
                _ReadOnlyGeneralSection(project: widget.project),
              SizedBox(height: 14.h),
              if (widget.isLeader)
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(
                        title: 'Commitment & Handoff Policy',
                        subtitle: 'Persisted workspace expectations',
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Expanded(
                            child: WorkspaceTextField(
                              controller: _weeklyHours,
                              label: 'Weekly hours',
                              hintText: 'e.g. 8',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: WorkspaceTextField(
                              controller: _durationWeeks,
                              label: 'Duration (weeks)',
                              hintText: 'e.g. 8',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: WorkspaceTokens.softSurfaceTint,
                          borderRadius: BorderRadius.circular(13.r),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Require exit handoff',
                                    style: WorkspaceTokens.cardTitleStyle(
                                      context: context,
                                      fontSize: 13.5.sp,
                                    ),
                                  ),
                                  Text(
                                    'Require members to submit a handoff before leaving.',
                                    style: WorkspaceTokens.captionStyle(
                                      context: context,
                                      fontSize: 11.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: _requireExitHandoff,
                              activeTrackColor: AppColors.primaryColor,
                              onChanged: (val) =>
                                  setState(() => _requireExitHandoff = val),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16.h),
                      WorkspacePrimaryButton(
                        label: 'Save Project Settings',
                        icon: Icons.save_outlined,
                        isLoading: state.submitting,
                        onPressed: _saveGeneralAndCommitment,
                      ),
                    ],
                  ),
                )
              else
                WorkspaceSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const WorkspaceSectionHeader(
                        title: 'Workspace Commitment',
                      ),
                      SizedBox(height: 10.h),
                      _InfoRow(
                        label: 'Weekly hours',
                        value: widget.project.commitment.weeklyHours > 0
                            ? '${widget.project.commitment.weeklyHours}h / week'
                            : 'Flexible',
                      ),
                      _InfoRow(
                        label: 'Duration',
                        value: widget.project.commitment.durationWeeks > 0
                            ? '${widget.project.commitment.durationWeeks} weeks'
                            : 'Ongoing',
                      ),
                      _InfoRow(
                        label: 'Exit handoff',
                        value: widget.project.commitment.requireExitHandoff
                            ? 'Required'
                            : 'Optional',
                      ),
                    ],
                  ),
                ),
              SizedBox(height: 14.h),
              WorkspaceSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WorkspaceSectionHeader(
                      title: 'Team & Leadership',
                      count: state.members.length,
                      actionLabel: 'Open Team',
                      onActionTap: () => Navigator.pop(context),
                    ),
                    SizedBox(height: 12.h),
                    if (primaryLeader != null)
                      _LeaderRow(
                        member: primaryLeader,
                        badgeLabel: 'Primary Leader',
                        badgeColor: AppColors.orangeColor,
                        badgeSoft: WorkspaceTokens.softOrange,
                      )
                    else
                      Text(
                        '${widget.project.members.length} active team members',
                        style: WorkspaceTokens.captionStyle(context: context),
                      ),
                    if (coLeaders.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      ...coLeaders.map(
                        (co) => Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: _LeaderRow(
                            member: co,
                            badgeLabel: 'Co-leader',
                            badgeColor: AppColors.primaryColor,
                            badgeSoft: AppColors.lightPurpleColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              WorkspaceSurface(
                borderColor: AppColors.redColor.withValues(alpha: 0.2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WorkspaceSectionHeader(
                      title: 'Danger Zone',
                      subtitle: 'Irreversible or restricted workspace actions',
                    ),
                    SizedBox(height: 12.h),
                    if (!_isPrimaryLeader)
                      WorkspaceDangerButton(
                        label: 'Request to Leave Project',
                        icon: Icons.exit_to_app_rounded,
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onOpenHandoffs();
                        },
                      )
                    else ...[
                      WorkspaceDangerButton(
                        label: _status == 'archived'
                            ? 'Restore Project to Published'
                            : 'Archive Project',
                        icon: Icons.archive_outlined,
                        isLoading: state.submitting,
                        onPressed: _toggleArchiveProject,
                      ),
                      SizedBox(height: 10.h),
                      const _UnavailableActionTile(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Transfer leadership',
                        reason: 'Unavailable: requires a trusted backend policy to reassign project ownership.',
                      ),
                      SizedBox(height: 8.h),
                      const _UnavailableActionTile(
                        icon: Icons.delete_outline_rounded,
                        title: 'Delete project permanently',
                        reason: 'Unavailable: requires a backend cascade policy for subcollections.',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addTech() {
    final value = _techInput.text.trim();
    if (value.isEmpty) return;
    if (!_techStack.contains(value)) {
      setState(() => _techStack.add(value));
    }
    _techInput.clear();
  }

  Future<void> _saveGeneralAndCommitment() async {
    if (!widget.isLeader) return;
    if (_name.text.trim().isEmpty) {
      AppToast.showToast(
        context: context,
        title: 'Action needed',
        description: 'Project name is required.',
        type: ToastificationType.warning,
      );
      return;
    }

    final rawHours = _weeklyHours.text.trim();
    final parsedHours = rawHours.isEmpty ? null : int.tryParse(rawHours);
    if (rawHours.isNotEmpty && (parsedHours == null || parsedHours <= 0)) {
      AppToast.showToast(
        context: context,
        title: 'Action needed',
        description: 'Weekly hours must be a positive number.',
        type: ToastificationType.warning,
      );
      return;
    }

    final rawWeeks = _durationWeeks.text.trim();
    final parsedWeeks = rawWeeks.isEmpty ? null : int.tryParse(rawWeeks);
    if (rawWeeks.isNotEmpty && (parsedWeeks == null || parsedWeeks <= 0)) {
      AppToast.showToast(
        context: context,
        title: 'Action needed',
        description: 'Duration weeks must be a positive number.',
        type: ToastificationType.warning,
      );
      return;
    }

    final changes = <String, dynamic>{
      'projectName': _name.text.trim(),
      'problemStatement': _statement.text.trim(),
      'domainId': _domain.text.trim(),
      'projectUrl': _url.text.trim(),
      'status': _status,
      'techStack': _techStack,
      'commitment.requireExitHandoff': _requireExitHandoff,
      if (parsedHours != null) 'commitment.weeklyHours': parsedHours,
      if (parsedWeeks != null) 'commitment.durationWeeks': parsedWeeks,
    };

    await context.read<WorkspaceManagementCubit>().updateProject(
      widget.project.id,
      changes,
      actorId: _userId,
    );
  }

  Future<void> _toggleArchiveProject() async {
    if (!_isPrimaryLeader) return;
    final archiving = _status != 'archived';
    final confirmed = await WorkspaceConfirmationDialog.show(
      context,
      title: archiving ? 'Archive Project?' : 'Restore Project?',
      message: archiving
          ? 'Archiving changes the project status to archived and hides it from active discovery while keeping all workspace history intact.'
          : 'Restoring sets the project status back to published.',
      confirmLabel: archiving ? 'Archive Project' : 'Restore Project',
      isDestructive: archiving,
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    final nextStatus = archiving ? 'archived' : 'published';
    final cubit = context.read<WorkspaceManagementCubit>();
    await cubit.updateProject(widget.project.id, {
      'status': nextStatus,
    }, actorId: _userId);
    if (mounted && cubit.state.error == null) {
      setState(() => _status = nextStatus);
    }
  }
}

class _SettingsHero extends StatelessWidget {
  const _SettingsHero({
    required this.project,
    required this.status,
    required this.isLeader,
  });

  final ProjectWorkspaceModel project;
  final String status;
  final bool isLeader;

  @override
  Widget build(BuildContext context) {
    final name = project.projectName.trim().isEmpty
        ? 'Untitled Project'
        : project.projectName.trim();
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: AppColors.whiteColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14.r),
            ),
            alignment: Alignment.center,
            child: Text(
              WorkspaceTokens.initialsFor(name, fallback: 'P'),
              style: WorkspaceTokens.headingStyle(
                context: context,
                color: AppColors.whiteColor,
                fontSize: 16.sp,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.headingStyle(
                    context: context,
                    color: AppColors.whiteColor,
                    fontSize: 17.sp,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  isLeader
                      ? 'Changes apply only to this project workspace.'
                      : 'Read-only project settings and exit options.',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: AppColors.whiteColor.withValues(alpha: 0.85),
                    fontSize: 11.5.sp,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          WorkspaceStatusBadge.projectStatus(status),
        ],
      ),
    );
  }
}

class _LeaderGeneralSection extends StatelessWidget {
  const _LeaderGeneralSection({
    required this.name,
    required this.statement,
    required this.domain,
    required this.url,
    required this.status,
    required this.isPrimaryLeader,
    required this.techStack,
    required this.techInput,
    required this.onStatusChanged,
    required this.onAddTech,
    required this.onRemoveTech,
  });

  final TextEditingController name;
  final TextEditingController statement;
  final TextEditingController domain;
  final TextEditingController url;
  final String status;
  final bool isPrimaryLeader;
  final List<String> techStack;
  final TextEditingController techInput;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onAddTech;
  final ValueChanged<String> onRemoveTech;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkspaceSectionHeader(title: 'General Information'),
          SizedBox(height: 12.h),
          WorkspaceTextField(controller: name, label: 'Project name'),
          SizedBox(height: 12.h),
          WorkspaceTextField(
            controller: statement,
            label: 'Description / problem statement',
            maxLines: 4,
            minLines: 3,
          ),
          SizedBox(height: 12.h),
          WorkspaceTextField(controller: domain, label: 'Domain / category'),
          SizedBox(height: 12.h),
          WorkspaceTextField(
            controller: url,
            label: 'Project link',
            prefixIcon: Icons.link_rounded,
          ),
          SizedBox(height: 14.h),
          Text(
            'Project status',
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children:
                [
                      'draft',
                      'published',
                      'completed',
                      if (isPrimaryLeader || status == 'archived') 'archived',
                    ]
                    .map(
                      (item) => _StatusOptionPill(
                        label: '${item[0].toUpperCase()}${item.substring(1)}',
                        selected: status == item,
                        onTap: () => onStatusChanged(item),
                      ),
                    )
                    .toList(),
          ),
          SizedBox(height: 16.h),
          Text(
            'Tech stack',
            style: WorkspaceTokens.captionStyle(
              context: context,
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
          SizedBox(height: 8.h),
          if (techStack.isNotEmpty) ...[
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: techStack
                  .map(
                    (tag) => WorkspaceTagPill(
                      label: tag,
                      onRemove: () => onRemoveTech(tag),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 10.h),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: techInput,
                  onSubmitted: (_) => onAddTech(),
                  style: WorkspaceTokens.bodyStyle(
                    context: context,
                    fontSize: 13.sp,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Add technology (e.g. Flutter)',
                    hintStyle: WorkspaceTokens.captionStyle(
                      context: context,
                      color: AppColors.blurcl,
                    ),
                    filled: true,
                    fillColor: WorkspaceTokens.softSurfaceTint,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: AppColors.bordercl),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(color: AppColors.bordercl),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              WorkspaceSecondaryButton(
                label: 'Add',
                compact: true,
                fullWidth: false,
                tinted: true,
                onPressed: onAddTech,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyGeneralSection extends StatelessWidget {
  const _ReadOnlyGeneralSection({required this.project});

  final ProjectWorkspaceModel project;

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WorkspaceSectionHeader(title: 'General Information'),
          SizedBox(height: 10.h),
          _InfoRow(label: 'Project name', value: project.projectName),
          _InfoRow(
            label: 'Domain',
            value: WorkspaceTokens.formatLabel(project.domainId),
          ),
          if (project.problemStatement.trim().isNotEmpty)
            _InfoRow(
              label: 'Description',
              value: project.problemStatement.trim(),
            ),
          if (project.projectUrl.trim().isNotEmpty)
            InkWell(
              onTap: () {
                Clipboard.setData(
                  ClipboardData(text: project.projectUrl.trim()),
                );
                AppToast.showToast(
                  context: context,
                  title: 'Completed successfully',
                  description: 'Project link copied',
                  type: ToastificationType.success,
                );
              },
              child: _InfoRow(
                label: 'Project link',
                value: project.projectUrl.trim(),
                highlight: true,
              ),
            ),
          if (project.techStack.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: project.techStack
                  .map((tag) => WorkspaceTagPill(label: tag))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusOptionPill extends StatelessWidget {
  const _StatusOptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11.r),
      child: AnimatedContainer(
        duration: WorkspaceTokens.fastDuration,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryColor
              : WorkspaceTokens.softSurfaceTint,
          borderRadius: BorderRadius.circular(11.r),
          border: Border.all(
            color: selected ? AppColors.primaryColor : AppColors.bordercl,
          ),
        ),
        child: Text(
          label,
          style: WorkspaceTokens.captionStyle(
            context: context,
            color: selected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 9.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105.w,
            child: Text(
              label,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.sp,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not provided' : value,
              textAlign: TextAlign.end,
              style: WorkspaceTokens.captionStyle(
                context: context,
                color: highlight
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({
    required this.member,
    required this.badgeLabel,
    required this.badgeColor,
    required this.badgeSoft,
  });

  final ProjectMemberProfile member;
  final String badgeLabel;
  final Color badgeColor;
  final Color badgeSoft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: WorkspaceTokens.softSurfaceTint,
        borderRadius: BorderRadius.circular(13.r),
      ),
      child: Row(
        children: [
          WorkspaceAvatar(
            name: member.displayName,
            initials: member.profile?.initials,
            photoUrl: member.profile?.photoUrl,
            size: 36.w,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.5.sp,
                  ),
                ),
                Text(
                  member.subtitle.isEmpty ? 'Team member' : member.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          ),
          WorkspaceStatusBadge(
            label: badgeLabel,
            color: badgeColor,
            backgroundColor: badgeSoft,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _UnavailableActionTile extends StatelessWidget {
  const _UnavailableActionTile({
    required this.icon,
    required this.title,
    required this.reason,
  });

  final IconData icon;
  final String title;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: WorkspaceTokens.softSlate.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(13.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18.sp,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 13.sp,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  reason,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.sp,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock_outline_rounded,
            size: 16.sp,
            color: AppColors.blurcl,
          ),
        ],
      ),
    );
  }
}
