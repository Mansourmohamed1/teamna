
import 'package:flutter/material.dart';

class LanguageTipCard extends StatelessWidget {
  const LanguageTipCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 79,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1E9F8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Color(0xFF8056B5),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You can change your preferred language '
              'whenever you want.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Color(0xFF63458A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
