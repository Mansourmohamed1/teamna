/// Adds an event once without resetting the original payload or retry state.
/// Returns whether the queue changed.
bool appendOutboxEvent(
  List<Map<String, dynamic>> queue, {
  required String key,
  required Map<String, dynamic> body,
  required int timestamp,
}) {
  if (queue.any((entry) => entry['key'] == key)) return false;
  queue.add({
    'key': key,
    'body': {...body, 'eventKey': key},
    'attempts': 0,
    'ts': timestamp,
  });
  return true;
}

/// Persists a serialized queue and fails visibly when the storage layer
/// declines the write. Callers must not treat an event as queued until this
/// operation succeeds.
Future<void> persistOutboxQueue({
  required String serializedQueue,
  required Future<bool> Function(String value) persist,
}) async {
  final persisted = await persist(serializedQueue);
  if (!persisted) {
    throw StateError('Notification outbox could not persist its queue.');
  }
}

/// Runs persistence and delivery operations in order, including after a failure.
class SerialOutboxOperations {
  Future<void> _pending = Future<void>.value();

  Future<void> schedule(Future<void> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.catchError((Object _) {});
    return next;
  }
}
