import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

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
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: context.appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          description,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            height: 1.6,
            color: context.appColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
