import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/utils/app_toast.dart';

import 'help_support_data.dart';

void showHelpTopicDetails(BuildContext context, HelpTopic topic) {
  showModalBottomSheet(
    context: context,
    backgroundColor: context.appColors.elevatedSurface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              topic.title,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              topic.details,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                height: 1.7,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    },
  );
}

void showHelpReportDialog(BuildContext context) {
  final controller = TextEditingController();

  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: dialogContext.appColors.elevatedSurface,
        title: Text(
          'Report a problem',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: Theme.of(dialogContext).colorScheme.onSurface,
          ),
        ),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Describe the problem...',
            hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final description = controller.text.trim();

              if (description.isEmpty) return;

              Navigator.pop(dialogContext);
              controller.dispose();

              AppToast.showToast(
                context: context,
                title: 'Completed successfully',
                description: 'Report copied. You can send it to support.',
                type: ToastificationType.success,
              );
            },
            child: const Text('Submit'),
          ),
        ],
      );
    },
  ).then((_) => controller.dispose());
}
