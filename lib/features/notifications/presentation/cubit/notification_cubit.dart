import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/features/notifications/presentation/cubit/notification_state.dart';

@injectable
class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit({
    required this._watchNotifications,
    required this._watchUnreadCount,
    required this._markNotificationRead,
    required this._markAllNotificationsRead,
  }) : super(const NotificationInitial());

  final WatchNotificationsUseCase _watchNotifications;
  final WatchUnreadNotificationCountUseCase _watchUnreadCount;
  final MarkNotificationReadUseCase _markNotificationRead;
  final MarkAllNotificationsReadUseCase _markAllNotificationsRead;

  StreamSubscription<List<AppNotificationEntity>>? _listSub;
  StreamSubscription<int>? _unreadSub;

  int _limit = 25;
  int _unreadCount = 0;
  NotificationCategory _selectedFilter = NotificationCategory.all;
  List<AppNotificationEntity> _latestList = const [];

  void startWatching() {
    emit(const NotificationLoading());
    _subscribeList();
    _unreadSub ??= _watchUnreadCount().listen(
      (count) {
        _unreadCount = count;
        if (!isClosed && state is NotificationLoaded) {
          emit((state as NotificationLoaded).copyWith(unreadCount: count));
        }
      },
      onError: (_) {},
    );
  }

  void _subscribeList() {
    _listSub?.cancel();
    _listSub = _watchNotifications(limit: _limit).listen(
      (items) {
        _latestList = items;
        if (!isClosed) {
          emit(
            NotificationLoaded(
              notifications: items,
              unreadCount: _unreadCount,
              selectedFilter: _selectedFilter,
              hasMore: items.length >= _limit,
            ),
          );
        }
      },
      onError: (e) {
        if (!isClosed) {
          emit(NotificationError('Could not load notifications: $e'));
        }
      },
    );
  }

  void selectFilter(NotificationCategory filter) {
    _selectedFilter = filter;
    if (state is NotificationLoaded) {
      emit((state as NotificationLoaded).copyWith(selectedFilter: filter));
    }
  }

  void loadMore() {
    _limit += 25;
    _subscribeList();
  }

  Future<void> markAsRead(String notificationId) async {
    if (state is NotificationLoaded) {
      final updated = _latestList
          .map(
            (n) => n.id == notificationId
                ? n.copyWith(isRead: true, readAt: DateTime.now())
                : n,
          )
          .toList(growable: false);
      _latestList = updated;
      emit(
        (state as NotificationLoaded).copyWith(
          notifications: updated,
          unreadCount: updated.where((n) => !n.isRead).length,
        ),
      );
    }
    await _markNotificationRead(notificationId);
  }

  Future<void> markAllAsRead() async {
    if (state is NotificationLoaded) {
      emit((state as NotificationLoaded).copyWith(isMarkingAll: true));
    }
    try {
      await _markAllNotificationsRead();
    } finally {
      if (!isClosed && state is NotificationLoaded) {
        emit((state as NotificationLoaded).copyWith(isMarkingAll: false));
      }
    }
  }

  @override
  Future<void> close() async {
    await _listSub?.cancel();
    await _unreadSub?.cancel();
    return super.close();
  }
}
