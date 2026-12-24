import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/create_team/data/datasources/create_team_remote_datasource.dart';
import 'package:t2mna/core/utils/app_toast.dart';

/// Optional project cover uploader with live domain-artwork fallback preview.
class ProjectCoverUploadCard extends StatefulWidget {
  const ProjectCoverUploadCard({
    super.key,
    required this.domain,
    required this.projectName,
    this.remoteImageUrl,
    this.localImagePath,
    this.removeCoverImage = false,
    this.uploadProgress,
    this.isBusy = false,
    required this.onImageSelected,
    required this.onRemoveImage,
    this.imagePickerOverride,
  });

  final String domain;
  final String projectName;
  final String? remoteImageUrl;
  final String? localImagePath;
  final bool removeCoverImage;
  final double? uploadProgress;
  final bool isBusy;
  final ValueChanged<String> onImageSelected;
  final VoidCallback onRemoveImage;
  final Future<String?> Function()? imagePickerOverride;

  @override
  State<ProjectCoverUploadCard> createState() => _ProjectCoverUploadCardState();
}

class _ProjectCoverUploadCardState extends State<ProjectCoverUploadCard> {
  final ImagePicker _picker = ImagePicker();
  bool _picking = false;

  bool get _hasLocal =>
      widget.localImagePath != null && widget.localImagePath!.trim().isNotEmpty;

  bool get _hasRemote =>
      !widget.removeCoverImage &&
      widget.remoteImageUrl != null &&
      widget.remoteImageUrl!.trim().isNotEmpty;

  bool get _hasCustom => _hasLocal || _hasRemote;

  Future<void> _pickImage() async {
    if (_picking || widget.isBusy) return;
    setState(() => _picking = true);
    try {
      String? pickedPath;
      if (widget.imagePickerOverride != null) {
        pickedPath = await widget.imagePickerOverride!();
      } else {
        final XFile? file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1200,
          imageQuality: 85,
        );
        pickedPath = file?.path;
      }

      if (!mounted || pickedPath == null || pickedPath.trim().isEmpty) return;

      final error = CreateTeamRemoteDataSourceImpl.validateCoverImageFile(
        File(pickedPath),
      );
      if (error != null) {
        AppToast.showToast(
          context: context,
          title: 'Something went wrong',
          description: error,
          type: ToastificationType.error,
        );
        return;
      }

      widget.onImageSelected(pickedPath);
    } catch (e) {
      if (!mounted) return;
      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description: 'Could not select image: $e',
        type: ToastificationType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final domainLabel = ProjectImageResolver.displayDomainLabel(widget.domain);
    final effectiveRemote = widget.removeCoverImage
        ? null
        : widget.remoteImageUrl;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Project cover image',
                  style: TextStyles.body.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: context.appColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.sp,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: context.appColors.selectedSurface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Text(
                  'Optional',
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: context.appColors.selected,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            _hasCustom
                ? 'Custom cover ready. You can replace or revert to your domain artwork anytime.'
                : 'No cover uploaded yet — your $domainLabel artwork is applied automatically.',
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: context.appColors.textSecondary,
              fontSize: 11.5.sp,
              height: 1.4,
            ),
          ),
          SizedBox(height: 12.h),
          Stack(
            children: [
              ProjectCoverImage(
                imageUrl: effectiveRemote,
                localFilePath: widget.localImagePath,
                domain: widget.domain,
                projectTitle: widget.projectName,
                aspectRatio: 16 / 9,
                borderRadius: BorderRadius.circular(14.r),
                overlayGradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.42),
                  ],
                  stops: const [0.5, 1.0],
                ),
              ),
              PositionedDirectional(
                bottom: 10.h,
                start: 10.w,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blackColor2.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    border: Border.all(
                      color: AppColors.whiteColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hasCustom
                            ? Icons.image_rounded
                            : Icons.auto_awesome_rounded,
                        size: 12.sp,
                        color: AppColors.whiteColor,
                      ),
                      SizedBox(width: 5.w),
                      Text(
                        _hasLocal
                            ? 'Custom cover selected'
                            : _hasRemote
                            ? 'Uploaded cover'
                            : 'Default · $domainLabel',
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: AppColors.whiteColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 10.5.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.uploadProgress != null)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.blackColor2.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        LinearProgressIndicator(
                          value: widget.uploadProgress,
                          backgroundColor: AppColors.whiteColor.withValues(
                            alpha: 0.25,
                          ),
                          color: AppColors.orangeColor,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusRound,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          'Uploading cover... ${(widget.uploadProgress! * 100).round()}%',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.whiteColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (_picking || widget.isBusy) ? null : _pickImage,
                  icon: _picking
                      ? SizedBox(
                          width: 14.w,
                          height: 14.w,
                          child: const AppLoadingIndicator(),
                        )
                      : Icon(
                          _hasCustom
                              ? Icons.swap_horiz_rounded
                              : Icons.add_photo_alternate_outlined,
                          size: 18.sp,
                        ),
                  label: Text(
                    _hasCustom ? 'Change cover' : 'Upload cover',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.sp,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.34),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ),
              if (_hasCustom) ...[
                SizedBox(width: 10.w),
                TextButton.icon(
                  onPressed: widget.isBusy ? null : widget.onRemoveImage,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18.sp,
                    color: context.appColors.error,
                  ),
                  label: Text(
                    'Remove',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: context.appColors.error,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.sp,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: context.appColors.error.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark
                          ? 0.20
                          : 0.10,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 11.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
