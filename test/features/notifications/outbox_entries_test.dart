import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/notifications/data/services/outbox_entries.dart';

void main() {
  test(
    'duplicate enqueue preserves payload and retry state after serialization',
    () {
      final queue = <Map<String, dynamic>>[];
      expect(
        appendOutboxEvent(
          queue,
          key: 'task_1',
          body: {'value': 1},
          timestamp: 10,
        ),
        isTrue,
      );
      queue.single['attempts'] = 3;
      final restored = (jsonDecode(jsonEncode(queue)) as List)
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList();
      expect(
        appendOutboxEvent(
          restored,
          key: 'task_1',
          body: {'value': 2},
          timestamp: 20,
        ),
        isFalse,
      );
      expect(restored.single['attempts'], 3);
      expect(restored.single['ts'], 10);
      expect(restored.single['body'], {'value': 1, 'eventKey': 'task_1'});
      expect(
        appendOutboxEvent(
          restored,
          key: 'task_2',
          body: {'value': 2},
          timestamp: 20,
        ),
        isTrue,
      );
      expect(restored, hasLength(2));
    },
  );

  test(
    'concurrent queue operations remain ordered and recover after failure',
    () async {
      final operations = SerialOutboxOperations();
      final gate = Completer<void>();
      final order = <int>[];
      final first = operations.schedule(() async {
        await gate.future;
        order.add(1);
      });
      final failed = operations.schedule(() async {
        order.add(2);
        throw StateError('delivery failed');
      });
      final failure = expectLater(failed, throwsStateError);
      final last = operations.schedule(() async => order.add(3));
      expect(order, isEmpty);
      gate.complete();
      await Future.wait([first, failure, last]);
      expect(order, [1, 2, 3]);
    },
  );

  test('outbox storage rejection is surfaced to the enqueue caller', () async {
    await expectLater(
      persistOutboxQueue(serializedQueue: '[]', persist: (_) async => false),
      throwsStateError,
    );
  });
}
