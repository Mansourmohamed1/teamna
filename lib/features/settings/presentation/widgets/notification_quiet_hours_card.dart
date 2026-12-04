
import 'package:flutter/material.dart';

import 'notification_settings_card.dart';
import 'notification_preference_tile.dart';

class NotificationQuietHoursCard extends StatefulWidget {
  const NotificationQuietHoursCard({super.key});

  @override
  State<NotificationQuietHoursCard> createState() =>
      _NotificationQuietHoursCardState();
}

class _NotificationQuietHoursCardState
    extends State<NotificationQuietHoursCard> {
  bool quietHoursEnabled = true;

  @override
  Widget build(BuildContext context) {
    return NotificationSettingsCard(
      children: [
        NotificationPreferenceTile(
          icon: Icons.dark_mode_outlined,
          iconBackground: const Color(0xFFEEE7FB),
          iconColor: const Color(0xFF5B3AA8),
          title: 'Quiet hours',
          subtitle: '10:00 PM – 7:00 AM',
          value: quietHoursEnabled,
          onChanged: (v) {
            setState(() => quietHoursEnabled = v);
          },
        ),
      ],
    );
  }
}
