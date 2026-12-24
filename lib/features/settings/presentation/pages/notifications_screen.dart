import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/notification_header.dart';

/// Preferences control push delivery. In-app notification history is retained.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _saving = false;
  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;
  static const _defaults = {
    'pushEnabled': true,
    'applicants': true,
    'tasks': true,
    'meetings': true,
    'team': true,
  };

  Future<void> _save(String uid, String key, bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final ref = FirebaseFirestore.instance
          .collection('notificationPreferences')
          .doc(uid);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final current = (await tx.get(ref)).data() ?? {};
        tx.set(ref, {
          for (final entry in _defaults.entries)
            entry.key: current[entry.key] ?? entry.value,
          key: value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'Could not save notification preferences.',
                'تعذر حفظ تفضيلات الإشعارات.',
              ),
            ),
          ),
        );
      }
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
        body: SafeArea(
        child: Column(
          children: [
            const NotificationHeader(),
            Expanded(
              child: uid == null
                  ? Center(
                      child: Text(
                        _t(
                          'Sign in to manage notifications.',
                          'سجل الدخول لإدارة الإشعارات.',
                        ),
                      ),
                    )
                  : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('notificationPreferences')
                          .doc(uid)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError)
                          return Center(
                            child: Text(
                              _t(
                                'Could not load preferences.',
                                'تعذر تحميل التفضيلات.',
                              ),
                            ),
                          );
                        if (!snapshot.hasData)
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        final data = snapshot.data!.data() ?? {};
                        final push = data['pushEnabled'] as bool? ?? true;
                        final labels = {
                          'pushEnabled': _t(
                            'Push notifications',
                            'الإشعارات الفورية',
                          ),
                          'applicants': _t('Applications', 'طلبات الانضمام'),
                          'tasks': _t('Tasks', 'المهام'),
                          'meetings': _t('Meetings', 'الاجتماعات'),
                          'team': _t('Team and invitations', 'الفريق والدعوات'),
                        };
                        return ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            Text(
                              _t('Delivery preferences', 'تفضيلات الإرسال'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _t(
                                'These settings control push alerts. Your inbox still keeps notifications.',
                                'تتحكم هذه الإعدادات في التنبيهات الفورية. تبقى الإشعارات في صندوق الوارد.',
                              ),
                            ),
                            const SizedBox(height: 16),
                            for (final entry in labels.entries)
                              SwitchListTile(
                                title: Text(entry.value),
                                value: data[entry.key] as bool? ?? true,
                                onChanged:
                                    _saving ||
                                        (entry.key != 'pushEnabled' && !push)
                                    ? null
                                    : (value) => _save(uid, entry.key, value),
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
