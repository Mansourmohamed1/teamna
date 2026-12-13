import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class LanguageTipCard extends StatelessWidget {
  const LanguageTipCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 79,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appColors.selectedSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: context.appColors.selected, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You can change your preferred language '
              'whenever you want.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: context.appColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
