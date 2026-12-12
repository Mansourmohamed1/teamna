import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_state.dart';
import 'package:t2mna/features/splash/presentation/splash_screen.dart';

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
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<bool> _logout(BuildContext context) async {
    final authCubit = sl<AuthCubit>();

    try {
      await authCubit.logout();

      if (authCubit.state is AuthLoggedOut) {
        if (!context.mounted) return false;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => SplashScreen()),
          (route) => false,
        );

        return true;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logout failed. Please try again.')),
        );
      }

      return false;
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong. Please try again.'),
          ),
        );
      }

      return false;
    } finally {
      await authCubit.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: TeamnaHomeBackground(
        child: SafeArea(
        child: Column(
          children: [
            // Header with back button
            SizedBox(
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Center(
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

                  Positioned(
                    left: 20,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Color(0xFF2D1B55),
                          size: 22,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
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
                          onTap: () =>
                              _navigateTo(context, const AccountScreen()),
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
                          onTap: () =>
                              _navigateTo(context, const NotificationsScreen()),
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
                          onTap: () =>
                              _navigateTo(context, const LanguageScreen()),
                        ),
                        SettingsItem(
                          icon: Icons.accessibility_new,
                          title: 'Appearance and accessibility',
                          iconBackground: const Color(0xFFFFE5B8),
                          iconColor: const Color(0xFFF58220),
                          onTap: () =>
                              _navigateTo(context, const AppearanceScreen()),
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
                          onTap: () =>
                              _navigateTo(context, const HelpSupportScreen()),
                        ),
                        SettingsItem(
                          icon: Icons.description_outlined,
                          title: 'Terms and conditions',
                          iconBackground: const Color(0xFFEEE7FB),
                          iconColor: const Color(0xFF4A2F94),
                          onTap: () =>
                              _navigateTo(context, const TermsScreen()),
                        ),
                        SettingsItem(
                          icon: Icons.info_outline,
                          title: 'About Teamna',
                          trailingText: 'v1.0.0',
                          iconBackground: const Color(0xFFFDE3CC),
                          iconColor: const Color(0xFFF58220),
                          onTap: () =>
                              _navigateTo(context, const AboutTeamnaScreen()),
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
                  userEmail: FirebaseAuth.instance.currentUser?.email ?? '',
                  onConfirm: () => _logout(context),
                );
              },
            ),
          ],
        ),
        ),
      ),
    );
  }
}
