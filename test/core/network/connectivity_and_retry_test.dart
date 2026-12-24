import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/Errors/error_keys.dart';
import 'package:t2mna/core/network/connection_banner.dart';
import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/core/network/network_error_classifier.dart';
import 'package:t2mna/core/network/retry_helper.dart';
import 'package:t2mna/core/theme/app_theme.dart';

void main() {
  group('ConnectivityService', () {
    test('detects offline, online, and unstable transitions without duplicates', () async {
      var online = false;
      final service = ConnectivityService(probe: () async => online);
      final events = <ConnectivityStatus>[];
      final sub = service.onStatusChanged.listen(events.add);

      await service.checkNow();
      expect(service.currentStatus, ConnectivityStatus.offline);

      // Noisy duplicate offline check should not emit again
      await service.checkNow();
      expect(events, [ConnectivityStatus.offline]);

      online = true;
      await service.checkNow();
      expect(service.currentStatus, ConnectivityStatus.online);

      // Two consecutive network failures -> unstable
      service.reportRequestFailure();
      expect(service.currentStatus, ConnectivityStatus.online);
      service.reportRequestFailure();
      expect(service.currentStatus, ConnectivityStatus.unstable);

      service.reportRequestSuccess();
      expect(service.currentStatus, ConnectivityStatus.online);

      await sub.cancel();
      service.dispose();
    });
  });

  group('NetworkErrorClassifier', () {
    test('classifies timeout, socket, permission-denied, and auth errors', () {
      expect(
        NetworkErrorClassifier.classify(TimeoutException('t')).kind,
        NetworkErrorKind.timeout,
      );
      expect(
        NetworkErrorClassifier.classify(const SocketException('s')).kind,
        NetworkErrorKind.offline,
      );
      final perm = NetworkErrorClassifier.classify(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      expect(perm.kind, NetworkErrorKind.permissionDenied);
      expect(perm.isRetryable, isFalse);
      expect(perm.failure.messageKey, ErrorKeys.permissionDenied);

      final auth = NetworkErrorClassifier.classify(
        FirebaseAuthException(code: 'wrong-password'),
      );
      expect(auth.isRetryable, isFalse);
      expect(auth.failure.messageKey, ErrorKeys.invalidCredentials);
    });
  });

  group('RetryHelper', () {
    test('retries transient failures and succeeds', () async {
      var attempts = 0;
      final result = await RetryHelper.run<String>(
        () async {
          attempts++;
          if (attempts < 3) throw TimeoutException('transient');
          return 'ok';
        },
        maxAttempts: 3,
        initialDelay: const Duration(milliseconds: 1),
      );
      expect(result, 'ok');
      expect(attempts, 3);
    });

    test('does not retry permanent permission-denied failure', () async {
      var attempts = 0;
      await expectLater(
        () => RetryHelper.run<void>(
          () async {
            attempts++;
            throw FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
            );
          },
          maxAttempts: 3,
          initialDelay: const Duration(milliseconds: 1),
        ),
        throwsA(isA<FirebaseException>()),
      );
      expect(attempts, 1);
    });
  });

  group('GlobalConnectionBanner', () {
    testWidgets('shows offline banner, then reconnected banner, then hides', (tester) async {
      var online = false;
      final service = ConnectivityService(probe: () async => online);
      await service.checkNow();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: GlobalConnectionBanner(
            connectivityService: service,
            child: const Scaffold(body: Text('Body')),
          ),
        ),
      );

      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);

      online = true;
      await service.checkNow();
      await tester.pump();
      expect(find.byIcon(Icons.wifi_rounded), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.byIcon(Icons.wifi_rounded), findsNothing);

      service.dispose();
    });
  });
}
