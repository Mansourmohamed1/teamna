import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:t2mna/core/services/external_link_service.dart';

class CopyLinkButton extends StatelessWidget {
  const CopyLinkButton({super.key, required this.url});

  final String url;

  Future<void> _copy(BuildContext context) async {
    final uri = ExternalLinkService.normalizeAndValidate(url);
    var message = 'Invalid link';
    if (uri != null) {
      try {
        await Clipboard.setData(ClipboardData(text: uri.toString()));
        message = 'Link copied';
      } catch (_) {
        message = 'Could not copy link';
      }
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Copy link',
    onPressed: () => _copy(context),
    icon: const Icon(Icons.copy_rounded),
  );
}
