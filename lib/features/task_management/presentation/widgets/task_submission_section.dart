import 'dart:io';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/shared/widgets/teamna_image_viewer.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class TaskSubmissionSection extends StatelessWidget {
  const TaskSubmissionSection({
    super.key,
    required this.projectId,
    required this.task,
    required this.submissions,
    required this.currentUserId,
    required this.canManage,
    required this.useCases,
  });

  final String projectId;
  final ProjectTaskModel task;
  final List<TaskSubmissionModel> submissions;
  final String currentUserId;
  final bool canManage;
  final TaskUseCases useCases;

  bool get _isAssignee =>
      currentUserId.isNotEmpty && task.assigneeId == currentUserId;

  bool get _canSubmit =>
      _isAssignee &&
      !task.isArchived &&
      task.status != ProjectTaskStatus.inReview &&
      task.status != ProjectTaskStatus.done;

  @override
  Widget build(BuildContext context) {
    final latest = submissions.isNotEmpty ? submissions.first : null;
    final hasPendingReview =
        latest != null && latest.status == TaskSubmissionStatus.pending;

    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceSectionHeader(
            title: 'Task Evidence & Review',
            trailing: hasPendingReview
                ? const WorkspaceStatusBadge(
                    label: 'Pending Review',
                    color: AppColors.orangeColor,
                    backgroundColor: AppColors.yellowColor,
                  )
                : null,
          ),
          SizedBox(height: 10.h),
          if (_canSubmit) ...[
            WorkspacePrimaryButton(
              label: submissions.isEmpty
                  ? 'Submit for Review'
                  : 'Resubmit for Review',
              icon: Icons.upload_file_rounded,
              onPressed: () => _openSubmitSheet(context),
            ),
            SizedBox(height: 12.h),
          ],
          if (canManage &&
              hasPendingReview &&
              latest.submittedBy != currentUserId)
            _LeaderReviewCard(
              submission: latest,
              onApprove: () => _review(context, latest, approved: true),
              onRequestChanges: () => _promptChangesComment(context, latest),
            ),
          if (submissions.isEmpty)
            Text(
              'No evidence submissions yet.',
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.5.sp,
              ),
            )
          else ...[
            if (canManage && hasPendingReview) SizedBox(height: 12.h),
            Text(
              'Submission History (${submissions.length})',
              style: WorkspaceTokens.bodyStyle(
                context: context,
                fontSize: 13.sp,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8.h),
            ...submissions.map((sub) => _SubmissionTile(submission: sub)),
          ],
        ],
      ),
    );
  }

  Future<void> _openSubmitSheet(BuildContext context) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.elevatedSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _SubmitEvidenceSheet(
        projectId: projectId,
        taskId: task.id,
        userId: currentUserId,
        useCases: useCases,
      ),
    );
    if (submitted == true && context.mounted) {
      AppToast.showToast(
        context: context,
        title: 'Completed successfully',
        description: 'Task submitted for review',
        type: ToastificationType.success,
      );
    }
  }

  Future<void> _review(
    BuildContext context,
    TaskSubmissionModel submission, {
    required bool approved,
    String? comment,
  }) async {
    try {
      await useCases.reviewSubmission(
        projectId: projectId,
        taskId: task.id,
        submissionId: submission.id,
        reviewerId: currentUserId,
        approved: approved,
        comment: comment,
      );
      if (!context.mounted) return;
      AppToast.showToast(
        context: context,
        title: approved ? 'Submission approved' : 'Changes requested',
        description: approved
            ? 'The task submission was approved.'
            : 'The submitter has been asked to make changes.',
        type: approved
            ? ToastificationType.success
            : ToastificationType.warning,
      );
    } catch (e) {
      if (!context.mounted) return;
      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description: 'Review failed: $e',
        type: ToastificationType.error,
      );
    }
  }

  Future<void> _promptChangesComment(
    BuildContext context,
    TaskSubmissionModel submission,
  ) async {
    var text = '';
    final comment = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Changes'),
        content: TextField(
          onChanged: (value) => text = value,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Explain what needs to be updated...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final comment = text.trim();
              if (comment.isEmpty) return;
              Navigator.pop(ctx, comment);
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (comment != null && comment.isNotEmpty && context.mounted) {
      await _review(context, submission, approved: false, comment: comment);
    }
  }
}

class _LeaderReviewCard extends StatefulWidget {
  const _LeaderReviewCard({
    required this.submission,
    required this.onApprove,
    required this.onRequestChanges,
  });

  final TaskSubmissionModel submission;
  final Future<void> Function() onApprove;
  final Future<void> Function() onRequestChanges;

  @override
  State<_LeaderReviewCard> createState() => _LeaderReviewCardState();
}

class _LeaderReviewCardState extends State<_LeaderReviewCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: context.appColors.selectedSurface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: context.appColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Leader Review Required',
            style: WorkspaceTokens.bodyStyle(
              context: context,
              fontSize: 13.sp,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6.h),
          Text(
            widget.submission.notes.isEmpty
                ? 'No completion notes.'
                : widget.submission.notes,
            style: WorkspaceTokens.bodyStyle(
              context: context,
              fontSize: 12.5.sp,
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: WorkspaceDangerButton(
                  label: 'Request Changes',
                  icon: Icons.edit_note_rounded,
                  onPressed: _busy ? null : () => _run(widget.onRequestChanges),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: WorkspacePrimaryButton(
                  label: 'Approve',
                  icon: Icons.check_rounded,
                  isLoading: _busy,
                  onPressed: _busy ? null : () => _run(widget.onApprove),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubmissionTile extends StatelessWidget {
  const _SubmissionTile({required this.submission});

  final TaskSubmissionModel submission;

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (submission.status) {
      TaskSubmissionStatus.pending => (
        'Pending',
        AppColors.orangeColor,
        AppColors.yellowColor,
      ),
      TaskSubmissionStatus.approved => (
        'Approved',
        AppColors.greenColor,
        AppColors.lightGreenColor,
      ),
      TaskSubmissionStatus.changesRequested => (
        'Changes Requested',
        AppColors.redColor,
        AppColors.lighRedColor,
      ),
    };

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: context.appColors.elevatedSurface,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WorkspaceStatusBadge(
                label: label,
                color: color,
                backgroundColor: bg,
              ),
              const Spacer(),
              if (submission.submittedAt != null)
                Text(
                  '${submission.submittedAt!.day}/${submission.submittedAt!.month}/${submission.submittedAt!.year}',
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    fontSize: 11.sp,
                  ),
                ),
            ],
          ),
          if (submission.notes.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              submission.notes,
              style: WorkspaceTokens.bodyStyle(
                context: context,
                fontSize: 12.5.sp,
              ),
            ),
          ],
          if (submission.attachments.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: submission.attachments.map((att) {
                if (att.isImage) {
                  return InkWell(
                    onTap: () {
                      final images = submission.attachments
                          .where((item) => item.isImage)
                          .map((item) => item.url)
                          .toList();
                      TeamnaImageViewer.open(
                        context,
                        images,
                        initialIndex: images.indexOf(att.url),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: CachedNetworkImage(
                        imageUrl: att.url,
                        width: 64.w,
                        height: 64.w,
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                }
                return ActionChip(
                  avatar: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: Text(att.name, overflow: TextOverflow.ellipsis),
                  onPressed: () =>
                      ExternalLinkService.openWithFeedback(context, att.url),
                );
              }).toList(),
            ),
          ],
          if (submission.reviewComment != null &&
              submission.reviewComment!.trim().isNotEmpty) ...[
            SizedBox(height: 8.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: context.appColors.card,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                'Reviewer: ${submission.reviewComment!}',
                style: WorkspaceTokens.captionStyle(
                  context: context,
                  fontSize: 12.sp,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SubmitEvidenceSheet extends StatefulWidget {
  const _SubmitEvidenceSheet({
    required this.projectId,
    required this.taskId,
    required this.userId,
    required this.useCases,
  });

  final String projectId;
  final String taskId;
  final String userId;
  final TaskUseCases useCases;

  @override
  State<_SubmitEvidenceSheet> createState() => _SubmitEvidenceSheetState();
}

class _SubmitEvidenceSheetState extends State<_SubmitEvidenceSheet> {
  late final String _submissionId = _newSubmissionId();
  final _notesController = TextEditingController();
  final List<_PendingAttachment> _files = [];
  bool _submitting = false;
  double _progress = 0;
  String? _error;
  final Map<_PendingAttachment, TaskAttachmentModel> _uploaded = {};

  String _newSubmissionId() {
    final random = Random.secure();
    final suffix = List<int>.generate(
      24,
      (_) => random.nextInt(256),
    ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return 'submission_$suffix';
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'pdf'],
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not open the file picker.');
      return;
    }
    if (!mounted) return;
    if (files.isEmpty) return;

    for (final picked in files) {
      final path = picked.path;
      if (path == null) continue;
      final file = File(path);
      final ext = CloudinaryUploadService.extractExtension(path);
      final isPdf = ext == 'pdf';
      final uploadType = isPdf ? UploadFileType.document : UploadFileType.image;
      final validationError = CloudinaryUploadService.validateFile(
        file,
        uploadType,
      );
      if (validationError != null) {
        setState(() => _error = validationError);
        continue;
      }
      setState(() {
        _error = null;
        _files.add(
          _PendingAttachment(
            file: file,
            name: picked.name,
            type: isPdf ? 'pdf' : 'image',
            uploadType: uploadType,
            size: file.lengthSync(),
          ),
        );
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final notes = _notesController.text.trim();
    if (notes.isEmpty && _files.isEmpty) {
      setState(() => _error = 'Please add completion notes or an attachment.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _progress = 0;
    });

    try {
      final uploaded = <TaskAttachmentModel>[];
      for (var i = 0; i < _files.length; i++) {
        final item = _files[i];
        final previous = _uploaded[item];
        if (previous != null) {
          uploaded.add(previous);
          continue;
        }
        final url = await widget.useCases.uploadSubmissionAttachment(
          file: item.file,
          fileType: item.uploadType,
          onProgress: (p) {
            if (!mounted) return;
            setState(() => _progress = (i + p) / _files.length);
          },
        );
        final attachment = TaskAttachmentModel(
          name: item.name,
          url: url,
          type: item.type,
          size: item.size,
          uploadedAt: DateTime.now(),
        );
        _uploaded[item] = attachment;
        uploaded.add(attachment);
      }

      await widget.useCases.submitTaskForReview(
        projectId: widget.projectId,
        taskId: widget.taskId,
        userId: widget.userId,
        submissionId: _submissionId,
        notes: notes,
        attachments: uploaded,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            16.h,
            20.w,
            MediaQuery.of(context).viewInsets.bottom + 24.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Submit Task for Review',
                style: WorkspaceTokens.headingStyle(
                  context: context,
                  fontSize: 17.sp,
                ),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Completion Notes',
                  hintText: 'Describe what you completed...',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 12.h),
              OutlinedButton.icon(
                onPressed: _submitting ? null : _pickFiles,
                icon: const Icon(Icons.attach_file_rounded),
                label: const Text('Add Evidence (PNG, JPG, WEBP, PDF)'),
              ),
              if (_files.isNotEmpty) ...[
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: _files
                      .asMap()
                      .entries
                      .map(
                        (entry) => Chip(
                          label: Text(
                            entry.value.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onDeleted: _submitting
                              ? null
                              : () =>
                                    setState(() => _files.removeAt(entry.key)),
                        ),
                      )
                      .toList(),
                ),
              ],
              if (_submitting) ...[
                SizedBox(height: 10.h),
                LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                ),
              ],
              if (_error != null) ...[
                SizedBox(height: 8.h),
                Text(
                  _error!,
                  style: TextStyle(color: AppColors.redColor, fontSize: 12.sp),
                ),
              ],
              SizedBox(height: 14.h),
              WorkspacePrimaryButton(
                label: _submitting ? 'Submitting...' : 'Submit for Review',
                isLoading: _submitting,
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingAttachment {
  const _PendingAttachment({
    required this.file,
    required this.name,
    required this.type,
    required this.uploadType,
    required this.size,
  });

  final File file;
  final String name;
  final String type;
  final UploadFileType uploadType;
  final int size;
}
