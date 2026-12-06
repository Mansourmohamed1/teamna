
import 'package:flutter/material.dart';

import 'privacy_settings_card.dart';
import 'active_session_tile.dart';

class ActiveSessionsCard extends StatelessWidget {
  final VoidCallback onSignOut;

  const ActiveSessionsCard({
    super.key,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return PrivacySettingsCard(
      children: [
        const ActiveSessionTile(
          icon: Icons.smartphone,
          device: 'Pixel 7 · This device',
          location: 'Cairo · Active now',
          isCurrent: true,
        ),
        ActiveSessionTile(
          icon: Icons.laptop_windows,
          device: 'Chrome on Windows',
          location: 'Giza · 3 days ago',
          onSignOut: onSignOut,
        ),
      ],
    );
  }
}
