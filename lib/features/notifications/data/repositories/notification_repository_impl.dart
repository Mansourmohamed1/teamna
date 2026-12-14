import 'package:injectable/injectable.dart';
import 'package:t2mna/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:t2mna/features/notifications/domain/repositories/notification_repository.dart';

@LazySingleton(as: NotificationRepositoryInterface)
class NotificationRepositoryImpl implements NotificationRepositoryInterface {
  NotificationRepositoryImpl(this._remoteDataSource);

  final NotificationRemoteDataSource _remoteDataSource;

  @override
  Stream<List<AppNotificationEntity>> watchNotifications({int limit = 25}) =>
      _remoteDataSource.watchNotifications(limit: limit);

  @override
  Stream<int> watchUnreadCount() => _remoteDataSource.watchUnreadCount();

  @override
  Future<void> markAsRead(String notificationId) =>
      _remoteDataSource.markAsRead(notificationId);

  @override
  Future<void> markAllAsRead() => _remoteDataSource.markAllAsRead();

  @override
  Future<void> registerDeviceToken(String token, {required String platform}) =>
      _remoteDataSource.registerDeviceToken(token, platform: platform);

  @override
  Future<void> removeDeviceToken(String token) =>
      _remoteDataSource.removeDeviceToken(token);
}
