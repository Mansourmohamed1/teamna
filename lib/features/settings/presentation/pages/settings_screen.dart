
import 'package:flutter/material.dart';

import '../widgets/settings_profile_card.dart';
import '../widgets/settings_group.dart';
import '../widgets/settings_logout_button.dart';
import '../widgets/logout_confirmation_sheet.dart';

import 'about_teamna_screen.dart';
import 'privacy_security_screen.dart';
import 'account_screen.dart';
import 'notifications_screen.dart';
import 'language_screen.dart';
import 'appearance_screen.dart';
import 'help_support_screen.dart';
import 'terms_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const Color background = Color(0xFFFBF0E6);

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(
              height: 56,
              child: Center(
                child: Text(
                  'Settings',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2D1B55),
                  ),
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SettingsProfileCard(),
                    const SizedBox(height: 16),

                    // Account
                    SettingsGroup(
                      title: 'Account',
                      children: [
                        SettingsItem(
                          icon: Icons.person_outline,
                          title: 'Account',
                          iconBackground: const Color(0xFFEEE7FB),
                          iconColor: const Color(0xFF4A2F94),
                          onTap: () => _navigateTo(
                            context,
                            const AccountScreen(),
                          ),
                        ),
                        SettingsItem(
                          icon: Icons.lock_outline,
                          title: 'Privacy and security',
                          iconBackground: const Color(0xFFD9F2EA),
                          iconColor: const Color(0xFF1B7A65),
                          onTap: () => _navigateTo(
                            context,
                            const PrivacySecurityScreen(),
                          ),
                        ),
                        SettingsItem(
                          icon: Icons.notifications_none,
                          title: 'Notifications',
                          iconBackground: const Color(0xFFFDE3CC),
                          iconColor: const Color(0xFFF58220),
                          onTap: () => _navigateTo(
                            context,
                            const NotificationsScreen(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    // Preferences
                    SettingsGroup(
                      title: 'Preferences',
                      children: [
                        SettingsItem(
                          icon: Icons.language,
                          title: 'Language',
                          trailingText: 'English',
                          iconBackground: const Color(0xFFE3DCFB),
                          iconColor: const Color(0xFF6B45B5),
                          onTap: () => _navigateTo(
                            context,
                            const LanguageScreen(),
                          ),
                        ),
                        SettingsItem(
                          icon: Icons.accessibility_new,
                          title: 'Appearance and accessibility',
                          iconBackground: const Color(0xFFFFE5B8),
                          iconColor: const Color(0xFFF58220),
                          onTap: () => _navigateTo(
                            context,
                            const AppearanceScreen(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    // Support
                    SettingsGroup(
                      title: 'Support',
                      children: [
                        SettingsItem(
                          icon: Icons.help_outline,
                          title: 'Help and support',
                          iconBackground: const Color(0xFFF9E6EE),
                          iconColor: const Color(0xFFC84B7A),
                          onTap: () => _navigateTo(
                            context,
                            const HelpSupportScreen(),
                          ),
                        ),
                        SettingsItem(
                          icon: Icons.description_outlined,
                          title: 'Terms and conditions',
                          iconBackground: const Color(0xFFEEE7FB),
                          iconColor: const Color(0xFF4A2F94),
                          onTap: () => _navigateTo(
                            context,
                            const TermsScreen(),
                          ),
                        ),
                        SettingsItem(
                          icon: Icons.info_outline,
                          title: 'About Teamna',
                          trailingText: 'v1.0.0',
                          iconBackground: const Color(0xFFFDE3CC),
                          iconColor: const Color(0xFFF58220),
                          onTap: () => _navigateTo(
                            context,
                            const AboutTeamnaScreen(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SettingsLogoutButton(
              onTap: () {
                LogoutConfirmationSheet.show(
                  context,
                  userEmail: 'mariam.ali@email.com',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
