import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/network/connectivity_service.dart';

void main() {
  test(
    'overlapping probes share work and cannot overwrite a newer request',
    () async {
      final probe = Completer<bool>();
      var calls = 0;
      final service = ConnectivityService(
        probe: () {
          calls++;
          return probe.future;
        },
      );
      final first = service.checkNow();
      final second = service.checkNow();
      service.reportRequestSuccess();
      probe.complete(false);
      expect(await first, ConnectivityStatus.online);
      expect(await second, ConnectivityStatus.online);
      expect(calls, 1);
      service.dispose();
    },
  );

  test(
    'probe exceptions produce offline state and a later check recovers',
    () async {
      var failing = true;
      final service = ConnectivityService(
        probe: () async {
          if (failing) throw const SocketException('offline');
          return true;
        },
      );
      expect(await service.checkNow(), ConnectivityStatus.offline);
      failing = false;
      expect(await service.checkNow(), ConnectivityStatus.online);
      service.dispose();
    },
  );

  test('repeatable reads report transient failures and recover', () async {
    final service = ConnectivityService(probe: () async => true);
    var calls = 0;
    final statuses = <ConnectivityStatus>[];
    service.statusNotifier.addListener(
      () => statuses.add(service.currentStatus),
    );
    final result = await service.runRead(() async {
      calls++;
      if (calls < 3) throw const SocketException('temporary');
      return 'loaded';
    });
    expect(result, 'loaded');
    expect(calls, 3);
    expect(statuses, [ConnectivityStatus.unstable, ConnectivityStatus.online]);
    service.dispose();
  });

  test('non-network errors do not repeat reads', () async {
    final service = ConnectivityService(probe: () async => true);
    var calls = 0;
    await expectLater(
      service.runRead<void>(() async {
        calls++;
        throw const FormatException('invalid');
      }),
      throwsFormatException,
    );
    expect(calls, 1);
    expect(service.currentStatus, ConnectivityStatus.online);
    service.dispose();
  });
}
