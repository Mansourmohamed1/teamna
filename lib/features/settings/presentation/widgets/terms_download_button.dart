import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'terms_content_card.dart';

class TermsDownloadButton extends StatefulWidget {
  const TermsDownloadButton({super.key, required this.isPrivacy});
  final bool isPrivacy;

  @override
  State<TermsDownloadButton> createState() => _TermsDownloadButtonState();
}

class _TermsDownloadButtonState extends State<TermsDownloadButton> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    final document = PdfDocument();
    try {
      final title = widget.isPrivacy ? 'Privacy policy' : 'Terms of service';
      final sections = widget.isPrivacy
          ? TermsContentCard.privacy
          : TermsContentCard.terms;
      for (final section in sections) {
        final page = document.pages.add();
        final size = page.getClientSize();
        PdfTextElement(
          text: 'Teamna — $title\n\n${section[0]}\n\n${section[1]}',
          font: PdfStandardFont(PdfFontFamily.helvetica, 14),
        ).draw(
          page: page,
          bounds: Rect.fromLTWH(0, 0, size.width, size.height),
        );
      }
      final bytes = Uint8List.fromList(await document.save());
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: widget.isPrivacy
                  ? 'teamna-privacy.pdf'
                  : 'teamna-terms.pdf',
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share the PDF.')),
        );
    } finally {
      document.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _busy ? null : _share,
      icon: const Icon(Icons.picture_as_pdf_outlined),
      label: const Text('Share PDF'),
    ),
  );
}
