
import 'package:flutter/material.dart';
import 'account_colors.dart';
import 'connected_account_tile.dart';

class ConnectedAccountsSection extends StatelessWidget {
  const ConnectedAccountsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Connected accounts',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: AccountColors.secondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AccountColors.white,
            border: Border.all(color: AccountColors.border),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x082D1B55),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: const Column(
            children: [
              ConnectedAccountTile(
                title: 'Google',
                subtitle: 'mariam.ali@email.com',
                icon: Icons.g_mobiledata,
                connected: true,
                iconBackground: AccountColors.blue,
              ),
              Divider(
                height: 1,
                color: AccountColors.border,
              ),
              ConnectedAccountTile(
                title: 'GitHub',
                subtitle: 'Show repos on your profile',
                icon: Icons.code,
                connected: false,
                iconBackground: AccountColors.lightPurple,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
