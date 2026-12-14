import 'package:flutter/material.dart';

import 'package:t2mna/core/theme/app_theme.dart';

import 'connected_account_tile.dart';

class ConnectedAccountsSection extends StatelessWidget {
  const ConnectedAccountsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Connected accounts',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.shadow
                    .withValues(alpha: 0.03),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              ConnectedAccountTile(
                title: 'Google',
                subtitle: 'mariam.ali@email.com',
                icon: Icons.g_mobiledata,
                connected: true,
                iconBackground: context.appColors.info.withValues(alpha: 0.14),
              ),
              Divider(height: 1, color: Theme.of(context).dividerColor),
              ConnectedAccountTile(
                title: 'GitHub',
                subtitle: 'Show repos on your profile',
                icon: Icons.code,
                connected: false,
                iconBackground: context.appColors.selectedSurface,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
