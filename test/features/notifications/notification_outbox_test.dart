import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';

class _FakeUser extends Fake implements User {
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async =>
      'fake-firebase-id-token';
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  final User? _user = _FakeUser();

  @override
  User? get currentUser => _user;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('delivers event on 200 OK and clears outbox', () async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      expect(req.headers['Authorization'], 'Bearer fake-firebase-id-token');
      return http.Response('{"ok":true}', 200);
    });

    final outbox = NotificationOutboxService(
      httpClient: client,
      auth: _FakeFirebaseAuth(),
      workerBaseUrl: 'https://worker.example.com',
    );

    await outbox.enqueueAndFlush(
      eventId: 'evt_1',
      endpoint: '/events/task-created',
      payload: {'projectId': 'p1', 'taskId': 't1'},
    );

    expect(calls, 1);
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('t2mna_notification_outbox_v1')!)
        as List<dynamic>;
    expect(saved, isEmpty);
  });

  test('keeps event in outbox with incremented retryCount on 500 error', () async {
    final client = MockClient((_) async => http.Response('Server error', 500));

    final outbox = NotificationOutboxService(
      httpClient: client,
      auth: _FakeFirebaseAuth(),
      workerBaseUrl: 'https://worker.example.com',
    );

    await outbox.enqueueAndFlush(
      eventId: 'evt_retry_1',
      endpoint: '/events/application-created',
      payload: {'applicationId': 'a1'},
    );

    // Enqueueing same eventId again does not duplicate it.
    await outbox.enqueueAndFlush(
      eventId: 'evt_retry_1',
      endpoint: '/events/application-created',
      payload: {'applicationId': 'a1'},
    );

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('t2mna_notification_outbox_v1')!)
        as List<dynamic>;
    expect(saved.length, 1);
    expect(saved.first['eventId'], 'evt_retry_1');
    expect(saved.first['retryCount'], 1);
  });

  test('drops event on 403 permanent rejection without retrying forever', () async {
    final client = MockClient((_) async => http.Response('Forbidden', 403));

    final outbox = NotificationOutboxService(
      httpClient: client,
      auth: _FakeFirebaseAuth(),
      workerBaseUrl: 'https://worker.example.com',
    );

    await outbox.enqueueAndFlush(
      eventId: 'evt_403',
      endpoint: '/events/task-updated',
      payload: {'projectId': 'p1', 'taskId': 't1'},
    );

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('t2mna_notification_outbox_v1')!)
        as List<dynamic>;
    expect(saved, isEmpty);
  });
}
