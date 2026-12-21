import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM background message received: ${message.messageId}');
}

class NotificationPayload {
  const NotificationPayload({
    required this.title,
    required this.body,
    required this.source,
  });

  final String title;
  final String body;
  final String source;
}

abstract class NotificationService {
  Future<String?> initialize({
    required void Function(NotificationPayload payload) onMessageReceived,
    required void Function(String token) onTokenRefreshed,
  });
  Future<String?> getToken();
  Future<AuthorizationStatus> getPermissionStatus();
  Future<void> showLocalNotification({
    required String title,
    required String body,
    int? id,
  });
}

class FcmService implements NotificationService {
  // ignore: prefer_initializing_formals
  FcmService({FirebaseMessaging? messaging}) : _messaging = messaging;

  static const _localChannel = MethodChannel(
    'id.ac.ith.lanjut_baca/notifications',
  );

  final FirebaseMessaging? _messaging;

  FirebaseMessaging get _fcm => _messaging ?? FirebaseMessaging.instance;

  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<String>? _tokenRefreshSub;

  @override
  Future<String?> initialize({
    required void Function(NotificationPayload payload) onMessageReceived,
    required void Function(String token) onTokenRefreshed,
  }) async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return null;
    }

    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    await _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
      final payload = _extractPayload(message, 'foreground');
      showLocalNotification(title: payload.title, body: payload.body);
      onMessageReceived(payload);
    });

    await _openedAppSub?.cancel();
    _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onMessageReceived(_extractPayload(message, 'background'));
    });

    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      onMessageReceived(_extractPayload(initialMessage, 'terminated'));
    }

    await _tokenRefreshSub?.cancel();
    // ignore: deprecated_member_use
    _tokenRefreshSub = _fcm.onTokenRefresh.listen(onTokenRefreshed);

    // ignore: deprecated_member_use
    return _fcm.getToken();
  }

  @override
  Future<String?> getToken() async {
    try {
      // ignore: deprecated_member_use
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AuthorizationStatus> getPermissionStatus() async {
    try {
      final settings = await _fcm.getNotificationSettings();
      return settings.authorizationStatus;
    } catch (_) {
      return AuthorizationStatus.notDetermined;
    }
  }

  @override
  Future<void> showLocalNotification({
    required String title,
    required String body,
    int? id,
  }) async {
    try {
      await _localChannel.invokeMethod<bool>('showLocalNotification', {
        'id': id ?? DateTime.now().millisecondsSinceEpoch.remainder(100000),
        'title': title,
        'body': body,
      });
    } catch (e) {
      debugPrint('Local notification skipped: $e');
    }
  }

  NotificationPayload _extractPayload(RemoteMessage message, String source) {
    return NotificationPayload(
      title: message.notification?.title ?? 'Pengingat LanjutBaca',
      body: message.notification?.body ?? 'Cek daftar bacaan kamu hari ini.',
      source: source,
    );
  }
}
