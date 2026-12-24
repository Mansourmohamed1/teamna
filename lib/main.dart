import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/features/notifications/data/services/notification_service.dart';
import 'package:t2mna/features/notifications/data/services/firestore_notification_listener_service.dart';
import 'package:t2mna/features/notifications/data/services/push_outbox.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/features/notifications/presentation/routing/notification_navigation_handler.dart';
import 'package:t2mna/firebase_options.dart';
import 'package:t2mna/teamna_app.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

String _firebaseEmulatorHost() {
  const configuredHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
  if (configuredHost.isNotEmpty) return configuredHost;
  if (kIsWeb) return '127.0.0.1';
  return defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
}

const _emulatorProjectId = String.fromEnvironment(
  'FIREBASE_EMULATOR_PROJECT_ID',
  defaultValue: 'demo-t2mna-local',
);

FirebaseOptions _firebaseOptions({required bool useEmulators}) {
  if (!useEmulators) return DefaultFirebaseOptions.currentPlatform;
  const projectId = _emulatorProjectId;
  return FirebaseOptions(
    apiKey: 'fake-api-key',
    appId: '1:123456789000:android:localemulator',
    messagingSenderId: '123456789000',
    projectId: projectId,
    storageBucket: '$projectId.appspot.com',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Required by the EasyLocalization widget in TeamnaApp; without it the app
  // crashes on launch, before the splash screen.
  await EasyLocalization.ensureInitialized();
  const useEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: _firebaseOptions(useEmulators: useEmulators),
      );
    } on FirebaseException catch (error) {
      // Android can create the default app through FirebaseInitProvider before
      // the Flutter integration-test isolate registers its Dart-side app list.
      if (error.code != 'duplicate-app') rethrow;
    }
  }
  if (useEmulators) {
    // Android may initialize the default app from google-services.json before
    // Dart runs. Refuse to proceed with a different project configuration.
    if (Firebase.app().options.projectId != _emulatorProjectId) {
      throw StateError(
        'Firebase emulator project does not match the native Firebase '
        'configuration. Use a matching debug-only google-services.json.',
      );
    }
    final host = _firebaseEmulatorHost();
    FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    FirebaseStorage.instance.useStorageEmulator(host, 9199);
  }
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
  // Every cross-user event is now delivered by the Cloudflare Worker (FCM),
  // which also works while the app is closed. The old in-app Firestore
  // listeners would show each event a second time, so they stay off.
  const useLocalListenerFallback = bool.fromEnvironment(
    'USE_LOCAL_NOTIFICATION_LISTENERS',
  );
  final firestoreNotificationListeners = FirestoreNotificationListenerService(
    getIt<NotificationService>(),
  );
  getIt.registerSingleton<FirestoreNotificationListenerService>(
    firestoreNotificationListeners,
  );
  if (useLocalListenerFallback) firestoreNotificationListeners.start();
  // Retries any push event that could not reach the Worker earlier.
  PushOutbox.instance.startLifecycleListener();
  // Must run before runApp so warm-start links reach us before the app widget.
  DeepLinkService.instance.init(rootNavigatorKey);
  runApp(TeamnaApp(navigatorKey: rootNavigatorKey));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    navHandler.markNavigationReady();
  });
}
