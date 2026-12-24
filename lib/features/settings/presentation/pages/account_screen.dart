import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/danger_zone_section.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;
  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  Future<void> _reset(String email) async {
    if (_busy) return;
    setState(() => _busy = true);
    var success = false;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      success = true;
    } catch (_) {
      // Display the failure without exposing authentication details.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? _t(
                  'Password reset email sent.',
                  'تم إرسال رسالة إعادة تعيين كلمة المرور.',
                )
              : _t(
                  'Could not send the reset email.',
                  'تعذر إرسال رسالة إعادة التعيين.',
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(_t('Account', 'الحساب')),
        ),
        body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, snapshot) {
          final user = snapshot.data ?? FirebaseAuth.instance.currentUser;
          if (user == null)
            return Center(
              child: Text(
                _t('Sign in to view your account.', 'سجل الدخول لعرض حسابك.'),
              ),
            );
          final providers = user.providerData.map((p) => p.providerId).toSet();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: Text(_t('Email', 'البريد الإلكتروني')),
                      subtitle: Text(user.email ?? '—'),
                      trailing: user.emailVerified
                          ? const Icon(Icons.verified_outlined)
                          : null,
                    ),
                    if (user.phoneNumber != null)
                      ListTile(
                        leading: const Icon(Icons.phone_outlined),
                        title: Text(_t('Phone', 'الهاتف')),
                        subtitle: Text(user.phoneNumber!),
                      ),
                    ListTile(
                      leading: const Icon(Icons.link),
                      title: Text(_t('Sign-in methods', 'طرق تسجيل الدخول')),
                      subtitle: Text(
                        providers
                            .map(
                              (p) => p == 'google.com'
                                  ? 'Google'
                                  : p == 'password'
                                  ? _t(
                                      'Email and password',
                                      'البريد وكلمة المرور',
                                    )
                                  : p,
                            )
                            .join(', '),
                      ),
                    ),
                    if (providers.contains('password') && user.email != null)
                      ListTile(
                        leading: const Icon(Icons.lock_reset),
                        title: Text(
                          _t('Reset password', 'إعادة تعيين كلمة المرور'),
                        ),
                        onTap: _busy ? null : () => _reset(user.email!),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const DangerZoneSection(),
            ],
          );
        },
      ),
      ),
    );
  }
}
