import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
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
}

@lazySingleton
class PushNotificationService {
  PushNotificationService(
    this._registerDeviceToken,
    this._removeDeviceToken,
  );

  final RegisterDeviceTokenUseCase _registerDeviceToken;
  final RemoveDeviceTokenUseCase _removeDeviceToken;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    't2mna_high_importance',
    'Teamna Notifications',
    description: 'Project, task, application, and team collaboration updates.',
    importance: Importance.high,
  );

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentToken;
  String? _lastHandledMessageId;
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

    _tokenRefreshSub = _messaging.onRegistered.listen((newToken) {
      _currentToken = newToken;
      _syncTokenIfSignedIn(newToken);
    });

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        await requestPermissionAndSyncToken();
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
    const settings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );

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
  }

  Future<void> requestPermissionAndSyncToken() async {
    try {
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await _messaging.register();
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
    } catch (e) {
      debugPrint('Failed to register FCM token: $e');
    }
  }

  Future<void> unregisterCurrentTokenOnLogout() async {
    final token = _currentToken;
    if (token == null || token.isEmpty) return;
    try {
      await _removeDeviceToken(token);
    } catch (e) {
      debugPrint('Failed to remove FCM token on logout: $e');
    }
  }

  Future<void> _showForegroundLocal(RemoteMessage message) async {
    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Teamna';
    final body =
        message.notification?.body ?? message.data['body']?.toString() ?? '';
    if (body.isEmpty && title.isEmpty) return;

    await _localNotifications.show(
      id: message.hashCode,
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
      payload: jsonEncode(message.data),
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
