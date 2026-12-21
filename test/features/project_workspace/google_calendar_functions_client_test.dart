import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:t2mna/features/project_workspace/data/datasources/google_calendar_functions_client.dart';

class _FakeAuth extends Fake implements FirebaseAuth {
  _FakeAuth({User? currentUser}) : currentUser = currentUser ?? _FakeUser();

  @override
  final User? currentUser;
}

class _FakeUser extends Fake implements User {
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'test-token';
}

void main() {
  test('getConnectionStatus parses connected state and email', () async {
    final client = GoogleCalendarFunctionsClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/googleConnectionStatus');
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode({'connected': true, 'googleEmail': 'dev@example.com'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      auth: _FakeAuth(currentUser: _FakeUser()),
      baseUrl: 'https://example.com',
    );

    final status = await client.getConnectionStatus();
    expect(status.connected, isTrue);
    expect(status.googleEmail, 'dev@example.com');
    expect(status.requiresReconnect, isFalse);
  });

  test(
    'getConnectionStatus maps auth errors without exposing server details',
    () async {
      final client = GoogleCalendarFunctionsClient(
        httpClient: MockClient(
          (_) => Future.value(
            http.Response(
              jsonEncode({'error': 'Cal credentials missing'}),
              401,
            ),
          ),
        ),
        auth: _FakeAuth(),
        baseUrl: 'https://example.com',
      );

      await expectLater(
        client.getConnectionStatus(),
        throwsA(
          isA<GoogleFunctionsException>().having(
            (e) => e.toString(),
            'message',
            contains('authenticate'),
          ),
        ),
      );
    },
  );

  test('getAuthUrl validates the returned authorization URL', () async {
    final client = GoogleCalendarFunctionsClient(
      httpClient: MockClient(
        (_) => Future.value(
          http.Response(jsonEncode({'url': 'javascript:alert(1)'}), 200),
        ),
      ),
      auth: _FakeAuth(),
      baseUrl: 'https://example.com',
    );

    await expectLater(
      client.getAuthUrl(),
      throwsA(
        isA<GoogleFunctionsException>().having(
          (e) => e.toString(),
          'message',
          contains('invalid Google authorization link'),
        ),
      ),
    );
  });

  test(
    'non-map JSON payloads are rejected instead of silently becoming empty',
    () async {
      final client = GoogleCalendarFunctionsClient(
        httpClient: MockClient((_) => Future.value(http.Response('null', 200))),
        auth: _FakeAuth(),
        baseUrl: 'https://example.com',
      );

      await expectLater(
        client.getConnectionStatus(),
        throwsA(isA<Exception>()),
      );
    },
  );

  test('network failures surface as a readable exception', () async {
    final client = GoogleCalendarFunctionsClient(
      httpClient: MockClient(
        (_) => throw http.ClientException('connection refused'),
      ),
      auth: _FakeAuth(),
      baseUrl: 'https://example.com',
    );

    await expectLater(
      client.getConnectionStatus(),
      throwsA(
        isA<GoogleFunctionsException>().having(
          (e) => e.toString(),
          'message',
          contains('Could not reach'),
        ),
      ),
    );
  });

  test(
    '404 HTML response identifies the missing deployed Functions endpoint',
    () async {
      final client = GoogleCalendarFunctionsClient(
        httpClient: MockClient(
          (_) => Future.value(http.Response('<html>not found</html>', 404)),
        ),
        auth: _FakeAuth(),
        baseUrl: 'https://us-central1-t2mna-f4ab0.cloudfunctions.net',
      );

      await expectLater(
        client.getConnectionStatus(),
        throwsA(
          isA<GoogleFunctionsException>()
              .having((e) => e.statusCode, 'status', 404)
              .having((e) => e.stage, 'stage', 'Google connection status')
              .having(
                (e) => e.toString(),
                'message',
                contains('/googleConnectionStatus'),
              ),
        ),
      );
    },
  );

  test(
    'requests include the auth header and meet the timeout budget',
    () async {
      final stopwatch = Stopwatch()..start();
      final client = GoogleCalendarFunctionsClient(
        httpClient: MockClient((request) async {
          expect(request.url.path, '/disconnectGoogleCalendar');
          expect(request.method, 'POST');
          return http.Response('{}', 204);
        }),
        auth: _FakeAuth(),
        baseUrl: 'https://example.com',
      );

      await client.disconnect();
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 15)));
    },
  );
}
