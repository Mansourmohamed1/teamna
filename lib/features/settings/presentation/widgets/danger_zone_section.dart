import 'package:flutter/material.dart';

import 'account_colors.dart';
import 'delete_account_tile.dart';

class DangerZoneSection extends StatelessWidget {
  const DangerZoneSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Danger zone',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AccountColors.secondary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const DeleteAccountTile(),
      ],
    );
  }
}
