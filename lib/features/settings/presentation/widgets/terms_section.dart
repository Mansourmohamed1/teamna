import 'package:flutter/material.dart';

import 'terms_colors.dart';

class TermsSection extends StatelessWidget {
  final String title;
  final String description;

  const TermsSection({
    super.key,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: TermsColors.primary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          description,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            height: 1.6,
            color: TermsColors.secondary,
          ),
        ),
      ],
    );
  }
}
