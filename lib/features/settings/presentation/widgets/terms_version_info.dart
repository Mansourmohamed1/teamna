import 'package:flutter/material.dart';
import 'terms_colors.dart';

class TermsVersionInfo extends StatelessWidget {
  const TermsVersionInfo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Last updated 1 Nov 2026',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: TermsColors.secondary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: TermsColors.lightPurple,
            borderRadius: BorderRadius.circular(30),
          ),
          child: const Text(
            'Version 1.2',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: TermsColors.purple,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}