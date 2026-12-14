import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists pending notification events in [SharedPreferences] and retries
/// delivery to the Cloudflare Worker with exponential backoff.
///
/// Limitations: Because this outbox is local to the device, pending events
/// cannot be delivered if the user uninstalls the app, clears app data, or
/// never reopens the app while online. Duplicate delivery is prevented by
/// deterministic [eventId] values enforced on the Worker via Firestore
/// `currentDocument.exists = false`.
@lazySingleton
class NotificationOutboxService {
  NotificationOutboxService({
    http.Client? httpClient,
    FirebaseAuth? auth,
    String? workerBaseUrl,
  }) : _httpClient = httpClient ?? http.Client(),
       _auth = auth ?? FirebaseAuth.instance,
       _workerBaseUrl =
           workerBaseUrl ??
           const String.fromEnvironment(
             'NOTIFICATION_WORKER_URL',
             defaultValue: '',
           );

  final http.Client _httpClient;
  final FirebaseAuth _auth;
  final String _workerBaseUrl;

  static const String _prefsKey = 't2mna_notification_outbox_v1';
  static const int _maxRetries = 10;
  static const List<Duration> _backoffSteps = [
    Duration(seconds: 5),
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
  ];

  bool _isFlushing = false;
  AppLifecycleListener? _lifecycleListener;

  void startLifecycleListener() {
    _lifecycleListener ??= AppLifecycleListener(onResume: flush);
  }

  Future<void> enqueueAndFlush({
    required String eventId,
    required String endpoint,
    required Map<String, dynamic> payload,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = _readQueue(prefs);
    if (!queue.any((e) => e['eventId'] == eventId)) {
      queue.add({
        'eventId': eventId,
        'endpoint': endpoint,
        'payload': {...payload, 'eventId': eventId},
        'retryCount': 0,
        'nextRetryAt': DateTime.now().millisecondsSinceEpoch,
      });
      await prefs.setString(_prefsKey, jsonEncode(queue));
    }
    await flush();
  }

  Future<void> flush() async {
    if (_isFlushing || _workerBaseUrl.trim().isEmpty) return;
    _isFlushing = true;
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) return;

      final prefs = await SharedPreferences.getInstance();
      final queue = _readQueue(prefs);
      if (queue.isEmpty) return;

      final now = DateTime.now().millisecondsSinceEpoch;
      final remaining = <Map<String, dynamic>>[];

      for (final item in queue) {
        final nextRetryAt = (item['nextRetryAt'] as num?)?.toInt() ?? 0;
        if (nextRetryAt > now) {
          remaining.add(item);
          continue;
        }

        final endpoint = item['endpoint']?.toString() ?? '';
        final payload = item['payload'] as Map<String, dynamic>? ?? {};
        final sent = await _postEvent(endpoint, payload, idToken);
        if (!sent) {
          final retries = ((item['retryCount'] as num?)?.toInt() ?? 0) + 1;
          if (retries <= _maxRetries) {
            final delay =
                _backoffSteps[(retries - 1).clamp(0, _backoffSteps.length - 1)];
            remaining.add({
              ...item,
              'retryCount': retries,
              'nextRetryAt': now + delay.inMilliseconds,
            });
          }
        }
      }

      await prefs.setString(_prefsKey, jsonEncode(remaining));
    } catch (e) {
      debugPrint('NotificationOutboxService flush error: $e');
    } finally {
      _isFlushing = false;
    }
  }

  Future<bool> _postEvent(
    String endpoint,
    Map<String, dynamic> payload,
    String idToken,
  ) async {
    try {
      final base = _workerBaseUrl.endsWith('/')
          ? _workerBaseUrl.substring(0, _workerBaseUrl.length - 1)
          : _workerBaseUrl;
      final uri = Uri.parse('$base$endpoint');
      final res = await _httpClient
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 8));
      // 2xx = delivered, 4xx = permanent client/auth rejection (do not retry forever).
      return res.statusCode >= 200 && res.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  List<Map<String, dynamic>> _readQueue(SharedPreferences prefs) {
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
  }

  void dispose() {
    _lifecycleListener?.dispose();
  }
}
