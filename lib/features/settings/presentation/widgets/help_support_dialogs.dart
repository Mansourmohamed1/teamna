import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:t2mna/core/theme/app_theme.dart';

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

Future<void> showHelpReportDialog(BuildContext context) async {
  String description = '';
  final report = await showDialog<String>(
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
          onChanged: (value) => description = value,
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
              if (description.trim().isNotEmpty)
                Navigator.pop(dialogContext, description.trim());
            },
            child: const Text('Open email'),
          ),
        ],
      );
    },
  );
  if (report == null || !context.mounted) return;
  final uri = Uri(
    scheme: 'mailto',
    path: 'support@teamna.app',
    queryParameters: {'subject': 'Teamna problem report', 'body': report},
  );
  bool opened = false;
  try {
    opened = await launchUrl(uri);
  } catch (_) {
    /* Show feedback below. */
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open an email app.')),
    );
  }
}
