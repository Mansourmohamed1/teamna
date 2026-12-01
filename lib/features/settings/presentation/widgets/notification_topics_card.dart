
import 'package:flutter/material.dart';

import 'notification_settings_card.dart';
import 'notification_preference_tile.dart';

class NotificationTopicsCard extends StatefulWidget {
  const NotificationTopicsCard({super.key});

  @override
  State<NotificationTopicsCard> createState() =>
      _NotificationTopicsCardState();
}

class _NotificationTopicsCardState
    extends State<NotificationTopicsCard> {
  bool applicants = true;
  bool tasks = true;
  bool blockers = true;
  bool productNews = false;

  @override
  Widget build(BuildContext context) {
    return NotificationSettingsCard(
      children: [
        NotificationPreferenceTile(
          icon: Icons.person_outline,
          iconBackground: const Color(0xFFEEE7FB),
          iconColor: const Color(0xFF5B3AA8),
          title: 'Applicants and join requests',
          value: applicants,
          onChanged: (v) => setState(() => applicants = v),
        ),
        NotificationPreferenceTile(
          icon: Icons.task_alt,
          iconBackground: const Color(0xFFFDE3CC),
          iconColor: const Color(0xFFA8530A),
          title: 'Tasks and team activity',
          value: tasks,
          onChanged: (v) => setState(() => tasks = v),
        ),
        NotificationPreferenceTile(
          icon: Icons.warning_amber_rounded,
          iconBackground: const Color(0xFFFBDCD9),
          iconColor: const Color(0xFFC62828),
          title: 'Blockers',
          value: blockers,
          onChanged: (v) => setState(() => blockers = v),
        ),
        const NotificationPreferenceTile(
          icon: Icons.sync,
          iconBackground: Color(0xFFFBEEC8),
          iconColor: Color(0xFF8A5A00),
          title: 'Scope changes',
          subtitle: 'Required · needs your confirmation',
          alwaysOn: true,
        ),
        const NotificationPreferenceTile(
          icon: Icons.verified_user_outlined,
          iconBackground: Color(0xFFD9F2EA),
          iconColor: Color(0xFF1B7A65),
          title: 'Verification updates',
          subtitle: 'Required · account status',
          alwaysOn: true,
        ),
        NotificationPreferenceTile(
          icon: Icons.info_outline,
          iconBackground: const Color(0xFFDBE7FB),
          iconColor: const Color(0xFF2A55A8),
          title: 'Product news',
          value: productNews,
          onChanged: (v) => setState(() => productNews = v),
        ),
      ],
    );
  }
}
