import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/presentation/widgets/profile_cv_panel.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});
  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  bool _saving = false;
  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  Future<void> _save(String uid, String key, bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'visibility.$key': value,
      });
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'Could not save privacy settings.',
                'تعذر حفظ إعدادات الخصوصية.',
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(_t('Privacy and security', 'الخصوصية والأمان')),
        ),
        body: uid == null
          ? Center(child: Text(_t('Sign in required.', 'يلزم تسجيل الدخول.')))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return Center(
                    child: Text(
                      _t('Could not load settings.', 'تعذر تحميل الإعدادات.'),
                    ),
                  );
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());
                final data = snapshot.data!.data() ?? {};
                final visibility = data['visibility'] is Map
                    ? data['visibility'] as Map
                    : const {};
                final labels = {
                  'showLinks': _t(
                    'Show social links',
                    'إظهار الروابط الاجتماعية',
                  ),
                  'showStats': _t(
                    'Show profile statistics',
                    'إظهار إحصاءات الملف',
                  ),
                  'showTraining': _t(
                    'Show training information',
                    'إظهار معلومات التدريب',
                  ),
                };
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      _t('Profile display', 'عرض الملف الشخصي'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _t(
                        'These options control what is displayed on your profile.',
                        'تتحكم هذه الخيارات فيما يظهر في ملفك الشخصي.',
                      ),
                    ),
                    Card(
                      child: Column(
                        children: [
                          for (final entry in labels.entries)
                            SwitchListTile(
                              title: Text(entry.value),
                              value:
                                  visibility[entry.key] as bool? ??
                                  data['${entry.key}Publicly'] as bool? ??
                                  true,
                              onChanged: _saving
                                  ? null
                                  : (v) => _save(uid, entry.key, v),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ProfileCvPanel(key: ValueKey(uid), uid: uid, isOwner: true),
                  ],
                );
              },
            ),
      ),
    );
  }
}
