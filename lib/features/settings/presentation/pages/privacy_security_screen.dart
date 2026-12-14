import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/utils/app_toast.dart';

import '../widgets/privacy_header.dart';
import '../widgets/profile_visibility_selector.dart';
import '../widgets/privacy_settings_card.dart';
import '../widgets/privacy_toggle_tile.dart';
import '../widgets/active_sessions_card.dart';
import '../widgets/privacy_tip_card.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  String visibility = 'Everyone';

  bool showVerifiedBadge = true;
  bool showGithubLink = true;
  bool twoStepVerification = true;
  bool newLoginAlerts = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const PrivacyHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 7, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Who can see your profile',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ProfileVisibilitySelector(
                      selectedValue: visibility,
                      onChanged: (value) {
                        setState(() => visibility = value);
                      },
                    ),
                    const SizedBox(height: 16),

                    PrivacySettingsCard(
                      children: [
                        PrivacyToggleTile(
                          icon: Icons.verified_user_outlined,
                          iconBackground: const Color(0xFFD9F2EA),
                          iconColor: const Color(0xFF1B7A65),
                          title: 'Show verified badge',
                          subtitle: 'On your profile and join requests',
                          value: showVerifiedBadge,
                          onChanged: (v) {
                            setState(() => showVerifiedBadge = v);
                          },
                        ),
                        PrivacyToggleTile(
                          icon: Icons.code,
                          iconBackground: const Color(0xFFEEE7FB),
                          iconColor: const Color(0xFF5B3AA8),
                          title: 'Show GitHub link',
                          subtitle: 'Visible to team leaders',
                          value: showGithubLink,
                          onChanged: (v) {
                            setState(() => showGithubLink = v);
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    PrivacySettingsCard(
                      children: [
                        PrivacyToggleTile(
                          icon: Icons.security,
                          iconBackground: const Color(0xFFFDE3CC),
                          iconColor: const Color(0xFFA8530A),
                          title: 'Two-step verification',
                          subtitle: 'Code from your phone at login',
                          value: twoStepVerification,
                          onChanged: (v) {
                            setState(() => twoStepVerification = v);
                          },
                        ),
                        PrivacyToggleTile(
                          icon: Icons.notifications_active_outlined,
                          iconBackground: const Color(0xFFFBEEC8),
                          iconColor: const Color(0xFF7A5410),
                          title: 'New login alerts',
                          subtitle: 'Email me about unknown devices',
                          value: newLoginAlerts,
                          onChanged: (v) {
                            setState(() => newLoginAlerts = v);
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Active sessions',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),

                    ActiveSessionsCard(
                      onSignOut: () {
                        AppToast.showToast(
                          context: context,
                          title: 'Not available yet',
                          description:
                              'Remote sign-out will be connected later.',
                          type: ToastificationType.info,
                        );
                      },
                    ),

                    const SizedBox(height: 28),
                    const PrivacyTipCard(),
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
