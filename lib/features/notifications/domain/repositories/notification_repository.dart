import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';

abstract class NotificationRepositoryInterface {
  Stream<List<AppNotificationEntity>> watchNotifications({int limit = 25});
  Stream<int> watchUnreadCount();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
  Future<void> registerDeviceToken(String token, {required String platform});
  Future<void> removeDeviceToken(String token);
}
