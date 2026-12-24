import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';

abstract class NotificationRepositoryInterface {
  Stream<List<AppNotificationEntity>> watchNotifications({int limit = 25});
  Stream<int> watchUnreadCount();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
  Future<void> archiveNotification(String notificationId);
  Future<void> unarchiveNotification(String notificationId);
  Future<void> deleteNotification(String notificationId);
  Future<void> restoreNotification(String notificationId);
  Future<void> registerDeviceToken(String token, {required String platform});
  Future<void> removeDeviceToken(String token);
}
