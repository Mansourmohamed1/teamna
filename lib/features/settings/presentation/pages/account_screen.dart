
import 'package:flutter/material.dart';

import '../widgets/account_colors.dart';
import '../widgets/account_page_header.dart';
import '../widgets/account_field_tile.dart';
import '../widgets/connected_accounts_section.dart';
import '../widgets/danger_zone_section.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AccountColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: AccountPageHeader(),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  7,
                  20,
                  40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AccountFieldTile(
                      label: 'Email',
                      value: 'mariam.ali@email.com',
                      icon: Icons.email_outlined,
                      verified: true,
                    ),

                    const SizedBox(height: 13),

                    const AccountFieldTile(
                      label: 'Phone',
                      value: '+20 100 123 4567',
                      icon: Icons.phone_iphone,
                    ),

                    const SizedBox(height: 13),

                    const AccountFieldTile(
                      label: 'Password',
                      value: '••••••••••',
                      icon: Icons.lock_outline,
                      actionText: 'Change',
                    ),

                    const SizedBox(height: 22),

                    const ConnectedAccountsSection(),

                    const SizedBox(height: 22),

                    const DangerZoneSection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
