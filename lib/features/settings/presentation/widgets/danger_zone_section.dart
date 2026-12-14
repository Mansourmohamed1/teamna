import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import 'delete_account_tile.dart';

class DangerZoneSection extends StatelessWidget {
  const DangerZoneSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Danger zone',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: context.appColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const DeleteAccountTile(),
      ],
    );
  }
}
