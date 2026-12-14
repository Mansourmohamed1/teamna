import 'package:equatable/equatable.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';

abstract class NotificationState extends Equatable {
  const NotificationState();

  @override
  List<Object?> get props => [];
}

class NotificationInitial extends NotificationState {
  const NotificationInitial();
}

class NotificationLoading extends NotificationState {
  const NotificationLoading();
}

class NotificationLoaded extends NotificationState {
  const NotificationLoaded({
    required this.notifications,
    required this.unreadCount,
    this.selectedFilter = NotificationCategory.all,
    this.hasMore = false,
    this.isMarkingAll = false,
  });

  final List<AppNotificationEntity> notifications;
  final int unreadCount;
  final NotificationCategory selectedFilter;
  final bool hasMore;
  final bool isMarkingAll;

  List<AppNotificationEntity> get filteredNotifications {
    switch (selectedFilter) {
      case NotificationCategory.all:
        return notifications;
      case NotificationCategory.unread:
        return notifications.where((n) => !n.isRead).toList(growable: false);
      case NotificationCategory.projects:
      case NotificationCategory.tasks:
      case NotificationCategory.team:
        return notifications
            .where((n) => n.category == selectedFilter)
            .toList(growable: false);
    }
  }

  NotificationLoaded copyWith({
    List<AppNotificationEntity>? notifications,
    int? unreadCount,
    NotificationCategory? selectedFilter,
    bool? hasMore,
    bool? isMarkingAll,
  }) {
    return NotificationLoaded(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      hasMore: hasMore ?? this.hasMore,
      isMarkingAll: isMarkingAll ?? this.isMarkingAll,
    );
  }

  @override
  List<Object?> get props => [
        notifications,
        unreadCount,
        selectedFilter,
        hasMore,
        isMarkingAll,
      ];
}

class NotificationError extends NotificationState {
  const NotificationError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}
