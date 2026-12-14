import 'package:injectable/injectable.dart';

/// Compatibility sink for legacy event call sites.
/// The Flutter client is receiver-only and never sends cross-user FCM.
@Deprecated('Cross-user delivery requires a trusted sender.')
@lazySingleton
class NotificationOutboxService {
  Future<void> enqueueAndFlush({
    required String eventId,
    required String endpoint,
    required Map<String, dynamic> payload,
  }) async {}
  void startLifecycleListener() {}
  Future<void> flush() async {}
  void dispose() {}
}
