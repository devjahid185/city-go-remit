import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_apps/src/services/auth_api.dart';
import 'package:flutter_apps/src/services/session_store.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushNotificationService {
  PushNotificationService._();

  static final instance = PushNotificationService._();

  final _api = AuthApi();
  static const _nativeNotifications = MethodChannel('city_go_remit/notifications');
  bool _initialized = false;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _requestPermission();
      await _configureForegroundBehavior();
      await registerSavedUserToken();

      FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
        await _registerToken(token);
      });

      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification != null) {
          _showSystemNotification(
            title: notification.title ?? 'Notification',
            body: notification.body ?? '',
          );
        }
      });
    } catch (error) {
      debugPrint('Firebase notification setup skipped: $error');
    }
  }

  Future<void> registerSavedUserToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.trim().isEmpty) return;
      await _registerToken(token);
    } catch (error) {
      debugPrint('Could not register notification token: $error');
    }
  }

  Future<void> unregisterCurrentToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.trim().isEmpty) return;
      await _api.removeNotificationToken(token: token);
    } catch (error) {
      debugPrint('Could not remove notification token: $error');
    }
  }

  Future<void> _requestPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
  }

  Future<void> _configureForegroundBehavior() async {
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _registerToken(String token) async {
    final session = await const SessionStore().load();
    final email = session.userEmail.trim();
    if (email.isEmpty) return;

    await _api.registerNotificationToken(
      email: email,
      token: token,
      platform: _platform,
      deviceName: _deviceName,
    );
  }

  String get _platform {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  String get _deviceName {
    if (kIsWeb) return 'Web';
    if (Platform.isAndroid) return 'Android Device';
    if (Platform.isIOS) return 'iOS Device';
    return 'Unknown Device';
  }

  Future<void> _showSystemNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      await _nativeNotifications.invokeMethod('showNotification', {
        'title': title,
        'body': body,
      });
    } catch (error) {
      debugPrint('Could not show foreground system notification: $error');
    }
  }
}
