import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/banner.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/upload_box.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/uploaded_file_tile.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/wizard_layout.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class VerifyStep extends StatelessWidget {
  final ProfileWizardData data;
  final VoidCallback onChanged;

  const VerifyStep({super.key, required this.data, required this.onChanged});

  static const _maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB

  Future<void> _pickFile(BuildContext context) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result == null || result.isEmpty) return;

    final file = result.single;

    if (file.path != null) {
      final size = File(file.path!).lengthSync();
      if (size > _maxFileSizeBytes) {
        if (context.mounted) {
          AppToast.showToast(
            context: context,
            title: 'Action needed',
            description: 'File size must be 5 MB or less.',
            type: ToastificationType.warning,
          );
        }
        return;
      }
    }

    data.fileName = file.name;
    data.filePath = file.path;
    onChanged();
  }

  String _fileInfo() {
    if (data.filePath == null) return 'Ready to upload';
    try {
      final bytes = File(data.filePath!).lengthSync();
      final mb = bytes / (1024 * 1024);
      return '${mb.toStringAsFixed(2)} MB · Ready to upload';
    } catch (_) {
      return 'Ready to upload';
    }
  }

  @override
  Widget build(BuildContext context) {
    return WizardStepLayout(
      title: 'Verify your track',
      subtitle: 'Get the verified badge so teams know your training is real.',
      children: [
        UploadBox(onTap: () => _pickFile(context)),
        if (data.fileName != null) ...[
          SizedBox(height: AppSizes.lg.h),
          UploadedFileTile(
            fileName: data.fileName!,
            info: _fileInfo(),
            onRemove: () {
              data.fileName = null;
              data.filePath = null;
              onChanged();
            },
          ),
        ],
        SizedBox(height: AppSizes.lg.h),
        const InfoBanner(
          icon: Icons.lock_outline,
          title: 'Private by design',
          message: 'Only platform admins can open your documents. They are stored in a private bucket.',
          backgroundColor: AppColors.lightGreenColor,
          accentColor: AppColors.greenColor,
        ),
      ],
    );
  }
}
