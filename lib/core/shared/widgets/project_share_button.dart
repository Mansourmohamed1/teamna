import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:t2mna/core/constants/app_links.dart';

/// Text shared through the platform share sheet.
abstract final class ProjectShareMessage {
  static String build({
    required String id,
    required String name,
    required String description,
    String? roleId,
  }) {
    final summary = description.trim().replaceAll(RegExp(r'\s+'), ' ');
    final short = summary.length > 180
        ? '${summary.substring(0, 177)}…'
        : summary;
    return [
      'T2MNA · $name',
      if (short.isNotEmpty) short,
      AppLinks.projectUri(id, roleId: roleId).toString(),
    ].join('\n');
  }
}

class ProjectShareButton extends StatelessWidget {
  const ProjectShareButton({
    super.key,
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: MaterialLocalizations.of(context).shareButtonLabel,
      onPressed: () async {
        final box = context.findRenderObject() as RenderBox?;
        final origin = box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size;
        try {
          await SharePlus.instance.share(
            ShareParams(
              text: ProjectShareMessage.build(
                id: id,
                name: name,
                description: description,
              ),
              sharePositionOrigin: origin,
            ),
          );
        } catch (_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(content: Text('Could not share project.')),
            );
        }
      },
      icon: const Icon(Icons.share_outlined),
    );
  }
}
