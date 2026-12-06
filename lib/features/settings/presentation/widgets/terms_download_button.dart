import 'package:flutter/material.dart';
import 'terms_colors.dart';

class TermsDownloadButton extends StatelessWidget {
  const TermsDownloadButton({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF download is not connected yet.'),
          ),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: TermsColors.white,
          border: Border.all(color: TermsColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Download as PDF',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: TermsColors.purple,
          ),
        ),
      ),
    );
  }
}