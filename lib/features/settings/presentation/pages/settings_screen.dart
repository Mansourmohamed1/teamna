import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_state.dart';
import 'package:t2mna/features/notifications/data/services/push_notification_service.dart';
import 'package:t2mna/features/splash/presentation/splash_screen.dart';
import 'package:t2mna/core/utils/app_toast.dart';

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

  String _label(BuildContext context, String english, String arabic) =>
      Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<bool> _logout(BuildContext context) async {
    final authCubit = sl<AuthCubit>();

    try {
      // This must happen while FirebaseAuth still exposes the current UID.
      await sl<PushNotificationService>().unregisterCurrentTokenOnLogout();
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
        AppToast.showToast(
          context: context,
          title: 'Something went wrong',
          description: 'Logout failed. Please try again.',
          type: ToastificationType.error,
        );
      }

      return false;
    } catch (_) {
      if (context.mounted) {
        AppToast.showToast(
          context: context,
          title: 'Something went wrong',
          description: 'Something went wrong. Please try again.',
          type: ToastificationType.error,
        );
      }

      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic =
        Theme.of(context).extension<AppSemanticColors>() ??
        (throw StateError('AppSemanticColors extension is missing'));

    return Scaffold(
      backgroundColor: semantic.background,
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
                    Center(
                      child: Text(
                        _label(context, 'Settings', 'الإعدادات'),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: semantic.textPrimary,
                        ),
                      ),
                    ),

                    PositionedDirectional(
                      start: 20,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: semantic.surface,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: Theme.of(context).colorScheme.onSurface,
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
                        title: _label(context, 'Account', 'الحساب'),
                        children: [
                          SettingsItem(
                            icon: Icons.person_outline,
                            title: _label(context, 'Account', 'الحساب'),
                            iconBackground: semantic.selectedSurface,
                            iconColor: semantic.selected,
                            onTap: () =>
                                _navigateTo(context, const AccountScreen()),
                          ),
                          SettingsItem(
                            icon: Icons.lock_outline,
                            title: _label(
                              context,
                              'Privacy and security',
                              'الخصوصية والأمان',
                            ),
                            iconBackground: semantic.success.withValues(
                              alpha: 0.14,
                            ),
                            iconColor: semantic.success,
                            onTap: () => _navigateTo(
                              context,
                              const PrivacySecurityScreen(),
                            ),
                          ),
                          SettingsItem(
                            icon: Icons.notifications_none,
                            title: _label(
                              context,
                              'Notifications',
                              'الإشعارات',
                            ),
                            iconBackground: semantic.warning.withValues(
                              alpha: 0.14,
                            ),
                            iconColor: semantic.warning,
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
                        title: _label(context, 'Preferences', 'التفضيلات'),
                        children: [
                          SettingsItem(
                            icon: Icons.language,
                            title: _label(context, 'Language', 'اللغة'),
                            trailingText:
                                Localizations.localeOf(context).languageCode ==
                                    'ar'
                                ? 'العربية'
                                : 'English',
                            iconBackground: semantic.selectedSurface,
                            iconColor: semantic.selected,
                            onTap: () =>
                                _navigateTo(context, const LanguageScreen()),
                          ),
                          SettingsItem(
                            icon: Icons.accessibility_new,
                            title: _label(
                              context,
                              'Appearance and accessibility',
                              'المظهر وإمكانية الوصول',
                            ),
                            iconBackground: semantic.warning.withValues(
                              alpha: 0.14,
                            ),
                            iconColor: semantic.warning,
                            onTap: () =>
                                _navigateTo(context, const AppearanceScreen()),
                          ),
                        ],
                      ),

                      const SizedBox(height: 11),

                      // Support
                      SettingsGroup(
                        title: _label(context, 'Support', 'الدعم'),
                        children: [
                          SettingsItem(
                            icon: Icons.help_outline,
                            title: _label(
                              context,
                              'Help and support',
                              'المساعدة والدعم',
                            ),
                            iconBackground: semantic.error.withValues(
                              alpha: 0.14,
                            ),
                            iconColor: semantic.error,
                            onTap: () =>
                                _navigateTo(context, const HelpSupportScreen()),
                          ),
                          SettingsItem(
                            icon: Icons.description_outlined,
                            title: _label(
                              context,
                              'Terms and conditions',
                              'الشروط والأحكام',
                            ),
                            iconBackground: semantic.selectedSurface,
                            iconColor: semantic.selected,
                            onTap: () =>
                                _navigateTo(context, const TermsScreen()),
                          ),
                          SettingsItem(
                            icon: Icons.info_outline,
                            title: _label(context, 'About Teamna', 'حول تيمنا'),
                            iconBackground: semantic.warning.withValues(
                              alpha: 0.14,
                            ),
                            iconColor: semantic.warning,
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
