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
    final active = notifications.where((n) => n.deletedAt == null);
    switch (selectedFilter) {
      case NotificationCategory.all:
        return active.where((n) => !n.isArchived).toList(growable: false);
      case NotificationCategory.unread:
        return active
            .where((n) => !n.isRead && !n.isArchived)
            .toList(growable: false);
      case NotificationCategory.archived:
        return active.where((n) => n.isArchived).toList(growable: false);
      case NotificationCategory.projects:
      case NotificationCategory.tasks:
      case NotificationCategory.team:
        return active
            .where((n) => !n.isArchived && n.category == selectedFilter)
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
