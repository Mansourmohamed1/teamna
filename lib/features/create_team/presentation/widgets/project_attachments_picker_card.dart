import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class ProjectAttachmentsPickerCard extends StatelessWidget {
  const ProjectAttachmentsPickerCard({
    super.key,
    required this.selectedFiles,
    required this.onFilesAdded,
    required this.onFileRemoved,
    this.isDisabled = false,
  });

  final List<PendingAttachmentFile> selectedFiles;
  final ValueChanged<List<PendingAttachmentFile>> onFilesAdded;
  final ValueChanged<int> onFileRemoved;
  final bool isDisabled;

  Future<void> _pickFiles(BuildContext context) async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;

    final added = <PendingAttachmentFile>[];
    for (final picked in files) {
      if (picked.path == null) continue;
      added.add(
        PendingAttachmentFile(
          file: File(picked.path!),
          fileName: picked.name,
          fileExtension: (picked.extension ?? '').trim().toLowerCase(),
          fileSizeBytes: File(picked.path!).lengthSync(),
        ),
      );
    }
    if (added.isNotEmpty) {
      onFilesAdded(added);
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Project Resources (Optional)',
                      style: TextStyles.subtitle.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Attach proposals, specs, or designs for your team.',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: isDisabled ? null : () => _pickFiles(context),
                icon: const Icon(Icons.attach_file_rounded, size: 18),
                label: const Text('Add Files'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryColor,
                ),
              ),
            ],
          ),
          if (selectedFiles.isNotEmpty) ...[
            SizedBox(height: 12.h),
            for (var i = 0; i < selectedFiles.length; i++) ...[
              if (i > 0) SizedBox(height: 8.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: semantic.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  border: Border.all(color: semantic.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      size: 18.sp,
                      color: AppColors.primaryColor,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedFiles[i].fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.body.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${selectedFiles[i].fileExtension.isEmpty ? 'FILE' : selectedFiles[i].fileExtension.toUpperCase()} · ${selectedFiles[i].formattedSize}',
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: isDisabled ? null : () => onFileRemoved(i),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18.sp,
                        color: semantic.textSecondary,
                      ),
                      tooltip: 'Remove',
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
