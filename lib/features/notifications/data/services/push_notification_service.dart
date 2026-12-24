import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:t2mna/firebase_options.dart';

/// Top-level background FCM handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  // Notification payloads are rendered by Android/iOS while the app is not
  // foregrounded. Data-only payloads reach this handler, but it intentionally
  // performs no UI or navigation work from the background isolate.
  debugPrint(
    'Background FCM message received (${message.data.keys.join(',')}).',
  );
}

@lazySingleton
class PushNotificationService {
  PushNotificationService(this._registerDeviceToken, this._removeDeviceToken);

  final RegisterDeviceTokenUseCase _registerDeviceToken;
  final RemoveDeviceTokenUseCase _removeDeviceToken;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
        't2mna_high_importance',
        'Teamna Notifications',
        description:
            'Project, task, application, and team collaboration updates.',
        importance: Importance.high,
      );

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentToken;
  String? _lastHandledMessageId;
  String? _lastForegroundMessageId;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  void Function(Map<String, dynamic> payload)? _onNotificationTap;

  Future<void> initialize({
    required void Function(Map<String, dynamic> payload) onNotificationTap,
  }) async {
    _onNotificationTap = onNotificationTap;
    if (_initialized) return;
    _initialized = true;

    await _initLocalNotifications();

    // Foreground messages -> single local notification (no duplicate FCM banner).
    _foregroundSub = FirebaseMessaging.onMessage.listen(_showForegroundLocal);

    // Background -> tapped notification.
    _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (msg) => _handleTapPayload(msg.data, messageId: msg.messageId),
    );

    // Terminated cold-start -> tapped notification.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleTapPayload(
        initialMessage.data,
        messageId: initialMessage.messageId,
      );
    }

    // In firebase_messaging 17.1.0 onRegistered emits an Installation ID
    // (FID), not an FCM registration token. onTokenRefresh emits FCM tokens.
    // ignore: deprecated_member_use
    _tokenRefreshSub = _messaging.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      unawaited(_syncTokenIfSignedIn(newToken));
    });

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        await requestPermissionAndSyncToken();
      } else {
        _currentToken = null;
      }
    });

    if (FirebaseAuth.instance.currentUser != null) {
      await requestPermissionAndSyncToken();
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (details) {
        final raw = details.payload;
        if (raw == null || raw.trim().isEmpty) return;
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          _handleTapPayload(
            decoded,
            messageId: decoded['notificationId']?.toString(),
          );
        } catch (e) {
          debugPrint('Local notification payload parse failed: $e');
        }
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_androidChannel);

    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.trim().isNotEmpty) {
      try {
        _handleTapPayload(
          Map<String, dynamic>.from(jsonDecode(launchPayload) as Map),
        );
      } catch (_) {
        debugPrint('Local notification launch payload was invalid.');
      }
    }
  }

  Future<void> requestPermissionAndSyncToken() async {
    try {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
      final settings = await _messaging.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Notification permission was denied.');
        return;
      }
      // getToken is deprecated in 17.1.0 in favor of register/onRegistered,
      // but that replacement emits a FID. This is the package API that returns
      // the actual FCM token required by FCM send APIs.
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('FCM registration token is unavailable.');
        return;
      }
      _currentToken = token;
      await _syncTokenIfSignedIn(token);
    } catch (e) {
      debugPrint('FCM permission/token sync skipped: $e');
    }
  }

  Future<void> _syncTokenIfSignedIn(String token) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    final platform = kIsWeb
        ? 'web'
        : Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
        ? 'android'
        : 'other';
    try {
      await _registerDeviceToken(token, platform: platform);
      debugPrint('FCM registration token stored for signed-in device.');
    } catch (e) {
      debugPrint('Failed to register FCM token: $e');
    }
  }

  Future<void> unregisterCurrentTokenOnLogout() async {
    _lastHandledMessageId = null;
    _lastForegroundMessageId = null;
    final token = _currentToken;
    if (token == null || token.isEmpty) return;
    try {
      await _removeDeviceToken(token);
    } catch (e) {
      debugPrint('Failed to remove FCM token on logout: $e');
    }
  }

  Future<void> _showForegroundLocal(RemoteMessage message) async {
    final messageKey =
        message.messageId ??
        '${message.data['notificationId'] ?? ''}:${message.sentTime?.millisecondsSinceEpoch ?? ''}';
    if (messageKey.isNotEmpty && _lastForegroundMessageId == messageKey) return;
    _lastForegroundMessageId = messageKey;
    final title =
        message.notification?.title ?? message.data['title']?.toString() ?? '';
    final body =
        message.notification?.body ??
        message.data['subtitle']?.toString() ??
        message.data['body']?.toString() ??
        '';
    if (body.isEmpty && title.isEmpty) return;

    await showLocalNotification(
      eventId: messageKey,
      title: title,
      body: body,
      payload: Map<String, dynamic>.from(message.data),
    );
  }

  /// Used by Firestore listeners while this app process is active only.
  Future<void> showLocalNotification({
    required String eventId,
    required String title,
    required String body,
    required Map<String, dynamic> payload,
  }) async {
    if (title.trim().isEmpty && body.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final prefs =
          (await FirebaseFirestore.instance
                  .collection('notificationPreferences')
                  .doc(uid)
                  .get())
              .data();
      final type = payload['type']?.toString() ?? '';
      final category = type.startsWith('application_')
          ? 'applicants'
          : type.startsWith('task_')
          ? 'tasks'
          : type.startsWith('meeting_')
          ? 'meetings'
          : 'team';
      if (prefs?['pushEnabled'] == false ||
          prefs?[category] == false ||
          FirebaseAuth.instance.currentUser?.uid != uid)
        return;
    } catch (e) {
      debugPrint('Notification preferences unavailable: $e');
      return;
    }
    await _localNotifications.show(
      id: eventId.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(payload),
    );
  }

  void _handleTapPayload(Map<String, dynamic> data, {String? messageId}) {
    final dedupKey = messageId ?? data['notificationId']?.toString();
    if (dedupKey != null &&
        dedupKey.isNotEmpty &&
        _lastHandledMessageId == dedupKey) {
      return;
    }
    _lastHandledMessageId = dedupKey;
    _onNotificationTap?.call(data);
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _authSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
  }
}
