
import 'package:flutter/material.dart';

import '../widgets/notification_header.dart';
import '../widgets/notification_section_label.dart';
import '../widgets/notification_channels_card.dart';
import '../widgets/notification_topics_card.dart';
import '../widgets/notification_quiet_hours_card.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF0E6),
      body: SafeArea(
        child: Column(
          children: [
            const NotificationHeader(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  7,
                  20,
                  20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const NotificationSectionLabel(
                      title: 'Channels',
                    ),

                    const SizedBox(height: 8),

                    const NotificationChannelsCard(),

                    const SizedBox(height: 12),

                    const NotificationSectionLabel(
                      title: 'What to tell me about',
                    ),

                    const SizedBox(height: 8),

                    const NotificationTopicsCard(),

                    const SizedBox(height: 12),

                    const NotificationQuietHoursCard(),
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
