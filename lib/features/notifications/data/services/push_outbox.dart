import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/features/notifications/data/services/outbox_entries.dart';

/// Thrown when the push Worker rejects or cannot process an event.
class PushSendException implements Exception {
  PushSendException(this.statusCode, this.body);
  final int statusCode;
  final String body;

  /// Network problems, 5xx, rate limits and expired tokens are worth retrying.
  bool get retryable =>
      statusCode == 0 ||
      statusCode == 401 ||
      statusCode == 408 ||
      statusCode == 429 ||
      statusCode >= 500;

  @override
  String toString() => 'PushSendException($statusCode): $body';
}

/// Talks to the trusted Cloudflare Worker. No FCM credentials live in the app.
///
/// The URL defaults to the deployed Worker so a plain `flutter run` works; it
/// can still be overridden with `--dart-define=T2MNA_PUSH_WORKER_URL=...`.
class PushEventSender {
  PushEventSender._();
  static final PushEventSender instance = PushEventSender._();

  static const endpoint = String.fromEnvironment(
    'T2MNA_PUSH_WORKER_URL',
    defaultValue:
        'https://t2mna-fcm-notifications.nqel-admin-control.workers.dev',
  );

  Future<void> send(
    Map<String, dynamic> body, {
    bool forceRefresh = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw PushSendException(401, 'signed out');
    final idToken = await user.getIdToken(forceRefresh);
    if (idToken == null || idToken.isEmpty) {
      throw PushSendException(401, 'no id token');
    }
    final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(endpoint),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw PushSendException(0, '$e');
    }
    if (response.statusCode == 401 && !forceRefresh) {
      return send(body, forceRefresh: true);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PushSendException(response.statusCode, response.body);
    }
    // The Worker reports exactly what happened; keep it in the debug console.
    debugPrint('Push ${body['eventType']} -> ${response.body}');
  }
}

/// Durable queue: every cross-user event is stored first, then delivered, and
/// retried on app start / resume until the Worker accepts it.
class PushOutbox {
  PushOutbox._();
  static final PushOutbox instance = PushOutbox._();

  static const _key = 't2mna_push_outbox_v2';
  static const _maxAttempts = 8;
  static const _maxAge = Duration(hours: 24);

  final _operations = SerialOutboxOperations();
  AppLifecycleListener? _lifecycle;

  // Serialize queue mutations with delivery so a flush cannot overwrite an
  // event added while the network request was in flight.
  Future<void> _schedule(Future<void> Function() operation) {
    return _operations.schedule(() async {
      try {
        await operation();
      } catch (e) {
        debugPrint('Push outbox operation failed: $e');
        rethrow;
      }
    });
  }

  void startLifecycleListener() {
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(flush()));
    unawaited(flush());
  }

  /// [body] must contain `eventType` plus the ids the Worker needs.
  Future<void> enqueue(String eventKey, Map<String, dynamic> body) =>
      _schedule(() => _enqueue(eventKey, body));

  Future<void> _enqueue(String eventKey, Map<String, dynamic> body) async {
    final prefs = await SharedPreferences.getInstance();
    final queue = _read(prefs);
    if (appendOutboxEvent(
      queue,
      key: eventKey,
      body: body,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    )) {
      await persistOutboxQueue(
        serializedQueue: jsonEncode(queue),
        persist: (value) => prefs.setString(_key, value),
      );
    }
    await _flush();
  }

  Future<void> flush() => _schedule(_flush);

  Future<void> _flush() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = _read(prefs);
      final keep = <Map<String, dynamic>>[];
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final entry in queue) {
        final attempts = (entry['attempts'] as num?)?.toInt() ?? 0;
        final age = Duration(
          milliseconds: now - ((entry['ts'] as num?)?.toInt() ?? now),
        );
        if (attempts >= _maxAttempts || age > _maxAge) continue;
        try {
          await PushEventSender.instance.send(
            Map<String, dynamic>.from(entry['body'] as Map),
          );
        } on PushSendException catch (e) {
          debugPrint('Push event ${entry['key']} failed: $e');
          if (e.retryable) keep.add({...entry, 'attempts': attempts + 1});
        } catch (e) {
          debugPrint('Push event ${entry['key']} failed: $e');
          keep.add({...entry, 'attempts': attempts + 1});
        }
      }
      await prefs.setString(_key, jsonEncode(keep));
    } catch (e) {
      debugPrint('Push outbox flush failed: $e');
    }
  }

  List<Map<String, dynamic>> _read(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
