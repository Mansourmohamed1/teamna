import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class TermsVersionInfo extends StatelessWidget {
  const TermsVersionInfo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Last updated 1 Nov 2026',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: context.appColors.textSecondary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: context.appColors.selectedSurface,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            'Version 1.2',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: context.appColors.selected,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
