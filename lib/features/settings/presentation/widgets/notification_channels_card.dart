
import 'package:flutter/material.dart';

import 'notification_settings_card.dart';
import 'notification_preference_tile.dart';

class NotificationChannelsCard extends StatefulWidget {
  const NotificationChannelsCard({super.key});

  @override
  State<NotificationChannelsCard> createState() =>
      _NotificationChannelsCardState();
}

class _NotificationChannelsCardState
    extends State<NotificationChannelsCard> {
  bool pushEnabled = true;
  bool emailEnabled = false;

  @override
  Widget build(BuildContext context) {
    return NotificationSettingsCard(
      children: [
        NotificationPreferenceTile(
          title: 'Push notifications',
          value: pushEnabled,
          onChanged: (v) => setState(() => pushEnabled = v),
        ),
        NotificationPreferenceTile(
          title: 'Email',
          value: emailEnabled,
          onChanged: (v) => setState(() => emailEnabled = v),
        ),
      ],
    );
  }
}
