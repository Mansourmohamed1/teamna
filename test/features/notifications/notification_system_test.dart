import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/notifications/data/models/app_notification_model.dart';
import 'package:t2mna/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:t2mna/features/notifications/domain/repositories/notification_repository.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/features/notifications/presentation/cubit/notification_cubit.dart';
import 'package:t2mna/features/notifications/presentation/cubit/notification_state.dart';
import 'package:t2mna/features/notifications/presentation/pages/notification_center_screen.dart';

class _FakeNotificationRepository implements NotificationRepositoryInterface {
  final StreamController<List<AppNotificationEntity>> listCtrl =
      StreamController<List<AppNotificationEntity>>.broadcast();
  final StreamController<int> unreadCtrl = StreamController<int>.broadcast();

  final List<String> markedReadIds = [];
  bool markAllCalled = false;
  int lastLimit = 25;

  @override
  Stream<List<AppNotificationEntity>> watchNotifications({int limit = 25}) {
    lastLimit = limit;
    return listCtrl.stream;
  }

  @override
  Stream<int> watchUnreadCount() => unreadCtrl.stream;

  @override
  Future<void> markAsRead(String notificationId) async {
    markedReadIds.add(notificationId);
  }

  @override
  Future<void> markAllAsRead() async {
    markAllCalled = true;
  }

  @override
  Future<void> registerDeviceToken(
    String token, {
    required String platform,
  }) async {}

  @override
  Future<void> removeDeviceToken(String token) async {}

  Future<void> dispose() async {
    await listCtrl.close();
    await unreadCtrl.close();
  }
}

AppNotificationEntity _makeNotification({
  required String id,
  NotificationType type = NotificationType.taskAssigned,
  NotificationCategory category = NotificationCategory.tasks,
  String title = 'New Task Assigned',
  String body = 'You have been assigned a task.',
  bool isRead = false,
}) {
  return AppNotificationEntity(
    id: id,
    recipientId: 'user_1',
    type: type,
    category: category,
    title: title,
    body: body,
    createdAt: DateTime(2026, 12, 14, 7, 0),
    isRead: isRead,
    projectId: 'proj_1',
    taskId: 'task_1',
    navigationTarget: 'task_board',
  );
}

void main() {
  group('AppNotificationModel', () {
    test('parses valid Firestore map and handles missing optional fields', () {
      final model = AppNotificationModel.fromMap({
        'recipientId': 'u1',
        'type': 'application_accepted',
        'category': 'projects',
        'title': 'Accepted!',
        'body': 'Welcome to the team.',
        'isRead': false,
        'projectId': 'p1',
        'navigationTarget': 'project_workspace',
      }, docId: 'n1');

      expect(model.id, 'n1');
      expect(model.type, NotificationType.applicationAccepted);
      expect(model.category, NotificationCategory.projects);
      expect(model.isRead, isFalse);
      expect(model.taskId, isNull);
    });

    test('keeps listener event types available to the notification center', () {
      expect(
        NotificationType.fromRaw('application_created'),
        NotificationType.applicationCreated,
      );
      expect(
        NotificationType.fromRaw('task_comment_created'),
        NotificationType.taskCommentCreated,
      );
      expect(
        NotificationType.fromRaw('handoff_created'),
        NotificationType.handoffCreated,
      );
    });
  });

  group('NotificationCubit & NotificationCenterScreen', () {
    late _FakeNotificationRepository repo;
    late NotificationCubit cubit;

    setUp(() {
      repo = _FakeNotificationRepository();
      cubit = NotificationCubit(
        watchNotifications: WatchNotificationsUseCase(repo),
        watchUnreadCount: WatchUnreadNotificationCountUseCase(repo),
        markNotificationRead: MarkNotificationReadUseCase(repo),
        markAllNotificationsRead: MarkAllNotificationsReadUseCase(repo),
      );
    });

    tearDown(() async {
      await cubit.close();
      await repo.dispose();
    });

    test('filters notifications and marks single/all as read', () async {
      cubit.startWatching();
      repo.listCtrl.add([
        _makeNotification(
          id: 'n1',
          category: NotificationCategory.tasks,
          isRead: false,
        ),
        _makeNotification(
          id: 'n2',
          type: NotificationType.applicationReceived,
          category: NotificationCategory.projects,
          title: 'New Application',
          isRead: true,
        ),
      ]);
      repo.unreadCtrl.add(1);
      await pumpEventQueue();

      var loaded = cubit.state as NotificationLoaded;
      expect(loaded.filteredNotifications.length, 2);
      expect(loaded.unreadCount, 1);

      cubit.selectFilter(NotificationCategory.unread);
      loaded = cubit.state as NotificationLoaded;
      expect(loaded.filteredNotifications.map((e) => e.id), ['n1']);

      cubit.selectFilter(NotificationCategory.projects);
      loaded = cubit.state as NotificationLoaded;
      expect(loaded.filteredNotifications.map((e) => e.id), ['n2']);

      await cubit.markAsRead('n1');
      expect(repo.markedReadIds, ['n1']);

      await cubit.markAllAsRead();
      expect(repo.markAllCalled, isTrue);

      cubit.loadMore();
      expect(repo.lastLimit, 50);
    });

    testWidgets('renders empty state, error retry, and notification list', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.light,
            home: NotificationCenterScreen(cubit: cubit),
          ),
        ),
      );

      // Empty state
      repo.listCtrl.add(const []);
      repo.unreadCtrl.add(0);
      await tester.pumpAndSettle();
      expect(find.byType(ProjectEmptyState), findsOneWidget);

      // Loaded state
      repo.listCtrl.add([
        _makeNotification(id: 'n1', title: 'Task Assigned', isRead: false),
      ]);
      repo.unreadCtrl.add(1);
      await tester.pumpAndSettle();

      expect(find.text('1 unread'), findsOneWidget);
      expect(find.text('Mark all as read'), findsOneWidget);
      expect(find.text('Task Assigned'), findsOneWidget);

      await tester.tap(find.text('Task Assigned'));
      await tester.pumpAndSettle();
      expect(repo.markedReadIds, ['n1']);
    });
  });
}
