import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/services/upload/attachment_download_service.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';
import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/Explore/presentation/cubit/project_attachments_cubit.dart';

class ProjectResourcesSection extends StatefulWidget {
  const ProjectResourcesSection({
    super.key,
    required this.projectId,
    required this.canManage,
  });

  final String projectId;
  final bool canManage;

  @override
  State<ProjectResourcesSection> createState() =>
      _ProjectResourcesSectionState();
}

class _ProjectResourcesSectionState extends State<ProjectResourcesSection> {
  final AttachmentDownloadService _downloadService =
      AttachmentDownloadService();
  String? _openingAttachmentId;

  String get projectId => widget.projectId;
  bool get canManage => widget.canManage;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;

    return BlocConsumer<ProjectAttachmentsCubit, ProjectAttachmentsState>(
      listener: (context, state) {
        if (state is ProjectAttachmentsLoaded && state.actionError != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.actionError!)));
        }
      },
      builder: (context, state) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: semantic.card,
            borderRadius: BorderRadius.circular(AppSizes.radiusXl),
            border: Border.all(color: semantic.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      children: [
                        Icon(
                          Icons.folder_copy_outlined,
                          size: 20.sp,
                          color: AppColors.primaryColor,
                        ),
                        SizedBox(width: 8.w),
                        Flexible(
                          child: Text(
                            'Project Resources',
                            style: TextStyles.subtitle.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (canManage)
                    TextButton.icon(
                      onPressed:
                          (state is ProjectAttachmentsLoaded &&
                              state.isUploading)
                          ? null
                          : () => _pickAndUpload(context),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Add'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryColor,
                        padding: EdgeInsets.symmetric(horizontal: 10.w),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                ],
              ),
              if (state is ProjectAttachmentsLoaded && state.isUploading) ...[
                SizedBox(height: 10.h),
                LinearProgressIndicator(
                  value: state.uploadProgress > 0 ? state.uploadProgress : null,
                  color: AppColors.primaryColor,
                  backgroundColor: semantic.border,
                ),
                SizedBox(height: 4.h),
                Text(
                  'Uploading resources...',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textSecondary,
                  ),
                ),
              ],
              SizedBox(height: 12.h),
              if (state is ProjectAttachmentsLoading ||
                  state is ProjectAttachmentsInitial)
                _buildLoading(semantic)
              else if (state is ProjectAttachmentsError)
                _buildError(context, semantic)
              else if (state is ProjectAttachmentsLoaded &&
                  state.attachments.isEmpty)
                _buildEmpty(semantic)
              else if (state is ProjectAttachmentsLoaded)
                Column(
                  children: [
                    for (var i = 0; i < state.attachments.length; i++) ...[
                      if (i > 0) SizedBox(height: 8.h),
                      _AttachmentTile(
                        attachment: state.attachments[i],
                        canManage: canManage,
                        isOpening:
                            _openingAttachmentId == state.attachments[i].id,
                        onOpen: () =>
                            _openAttachment(context, state.attachments[i]),
                        onDelete: () =>
                            _confirmDelete(context, state.attachments[i]),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoading(AppSemanticColors semantic) {
    return Skeletonizer(
      enabled: true,
      child: Container(
        height: 58.h,
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, AppSemanticColors semantic) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: semantic.border),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: AppColors.redColor),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              'Could not load project resources.',
              style: TextStyles.caption.copyWith(
                fontFamily: AppFonts.Poppins,
                color: semantic.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => context
                .read<ProjectAttachmentsCubit>()
                .watchAttachments(projectId),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(AppSemanticColors semantic) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 12.w),
      decoration: BoxDecoration(
        color: semantic.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: semantic.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.attach_file_rounded,
            color: semantic.textSecondary,
            size: 26.sp,
          ),
          SizedBox(height: 6.h),
          Text(
            'No resources attached yet',
            style: TextStyles.body.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (canManage) ...[
            SizedBox(height: 2.h),
            Text(
              'Upload proposals, specs, or designs for your team.',
              textAlign: TextAlign.center,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                color: semantic.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickAndUpload(BuildContext context) async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty || !context.mounted) return;

    final pending = <PendingAttachmentFile>[];
    for (final picked in files) {
      if (picked.path == null) continue;
      final file = File(picked.path!);
      final ext = (picked.extension ?? '').trim().toLowerCase();
      pending.add(
        PendingAttachmentFile(
          file: file,
          fileName: picked.name,
          fileExtension: ext,
          fileSizeBytes: file.lengthSync(),
        ),
      );
    }

    if (pending.isEmpty || !context.mounted) return;
    await context.read<ProjectAttachmentsCubit>().uploadFiles(
      projectId: projectId,
      files: pending,
    );
  }

  Future<void> _openAttachment(
    BuildContext context,
    ProjectAttachmentModel attachment,
  ) async {
    if (_openingAttachmentId == attachment.id) return;

    setState(() => _openingAttachmentId = attachment.id);
    try {
      final result = await _downloadService.downloadAndOpen(
        id: attachment.id,
        url: attachment.downloadUrl,
        fileName: attachment.fileName,
        fileExtension: attachment.fileExtension,
      );
      if (!result.success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.errorMessage ?? 'Could not open file.'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _openAttachment(context, attachment),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingAttachmentId = null);
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProjectAttachmentModel attachment,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Resource'),
        content: Text('Remove "${attachment.fileName}" from this project?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.redColor),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<ProjectAttachmentsCubit>().deleteAttachment(
        projectId: projectId,
        attachment: attachment,
      );
    }
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.attachment,
    required this.canManage,
    required this.onOpen,
    required this.onDelete,
    this.isOpening = false,
  });

  final ProjectAttachmentModel attachment;
  final bool canManage;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final bool isOpening;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final ext = attachment.fileExtension.toUpperCase();

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: semantic.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(color: semantic.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                _iconForExtension(attachment.fileExtension),
                color: AppColors.primaryColor,
                size: 20.sp,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attachment.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.body.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${ext.isEmpty ? 'FILE' : ext} · ${attachment.formattedSize}',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isOpening)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: AppLoadingIndicator(size: 20),
              )
            else
              IconButton(
                onPressed: onOpen,
                icon: Icon(
                  Icons.open_in_new_rounded,
                  size: 18.sp,
                  color: semantic.textSecondary,
                ),
                tooltip: 'Open',
              ),
            if (canManage)
              IconButton(
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18.sp,
                  color: AppColors.redColor,
                ),
                tooltip: 'Remove',
              ),
          ],
        ),
      ),
    );
  }

  IconData _iconForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'webp':
        return Icons.image_outlined;
      case 'doc':
      case 'docx':
      case 'txt':
        return Icons.description_outlined;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_outlined;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_outlined;
      case 'zip':
      case 'rar':
        return Icons.folder_zip_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }
}
