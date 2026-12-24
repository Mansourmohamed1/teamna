import 'package:injectable/injectable.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:t2mna/features/notifications/domain/repositories/notification_repository.dart';

@injectable
class WatchNotificationsUseCase {
  WatchNotificationsUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Stream<List<AppNotificationEntity>> call({int limit = 25}) =>
      _repository.watchNotifications(limit: limit);
}

@injectable
class WatchUnreadNotificationCountUseCase {
  WatchUnreadNotificationCountUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Stream<int> call() => _repository.watchUnreadCount();
}

@injectable
class MarkNotificationReadUseCase {
  MarkNotificationReadUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String notificationId) =>
      _repository.markAsRead(notificationId);
}

@injectable
class MarkAllNotificationsReadUseCase {
  MarkAllNotificationsReadUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call() => _repository.markAllAsRead();
}

@injectable
class ArchiveNotificationUseCase {
  ArchiveNotificationUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String notificationId) =>
      _repository.archiveNotification(notificationId);
}

@injectable
class UnarchiveNotificationUseCase {
  UnarchiveNotificationUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String notificationId) =>
      _repository.unarchiveNotification(notificationId);
}

@injectable
class DeleteNotificationUseCase {
  DeleteNotificationUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String notificationId) =>
      _repository.deleteNotification(notificationId);
}

@injectable
class RestoreNotificationUseCase {
  RestoreNotificationUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String notificationId) =>
      _repository.restoreNotification(notificationId);
}

@injectable
class RegisterDeviceTokenUseCase {
  RegisterDeviceTokenUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String token, {required String platform}) =>
      _repository.registerDeviceToken(token, platform: platform);
}

@injectable
class RemoveDeviceTokenUseCase {
  RemoveDeviceTokenUseCase(this._repository);
  final NotificationRepositoryInterface _repository;

  Future<void> call(String token) => _repository.removeDeviceToken(token);
}
