import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_service.dart';
import 'package:t2mna/features/notifications/data/services/firestore_notification_listener_service.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/features/notifications/presentation/routing/notification_navigation_handler.dart';
import 'package:t2mna/firebase_options.dart';
import 'package:t2mna/teamna_app.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await configureDependencies();
  await ScreenUtil.ensureScreenSize();
  await initServiceLocator();

  final navHandler = NotificationNavigationHandler(
    navigatorKey: rootNavigatorKey,
    markNotificationRead: getIt<MarkNotificationReadUseCase>(),
  );
  getIt.registerSingleton<NotificationNavigationHandler>(navHandler);

  await getIt<NotificationService>().initialize(
    onNotificationTap: navHandler.handlePushPayload,
  );
  final firestoreNotificationListeners = FirestoreNotificationListenerService(
    getIt<NotificationService>(),
  );
  getIt.registerSingleton<FirestoreNotificationListenerService>(
    firestoreNotificationListeners,
  );
  firestoreNotificationListeners.start();
  runApp(TeamnaApp(navigatorKey: rootNavigatorKey));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    navHandler.markNavigationReady();
  });
}
