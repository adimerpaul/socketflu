import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../config/app_config.dart';
import 'notification_service.dart';

typedef SendDeviceToken = Future<void> Function({
  required int userId,
  required String token,
});

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  DartPluginRegistrant.ensureInitialized();
  final options = AppConfig.firebaseOptions;
  if (Firebase.apps.isEmpty && options != null) {
    await Firebase.initializeApp(options: options);
  }
  final notificationService = NotificationService();
  await notificationService.init(requestPermission: false);
  final body = message.notification?.body ?? message.data['message'];
  if (body == null || body.toString().trim().isEmpty) {
    return;
  }
  await notificationService.showIncomingMessage(
    title: message.notification?.title ?? 'Nuevo mensaje',
    body: body.toString(),
  );
}

class FirebasePushService {
  final NotificationService notificationService;

  FirebasePushService({required this.notificationService});

  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<String>? _tokenRefreshSub;
  SendDeviceToken? _sendDeviceToken;
  int? _userId;
  bool _enabled = false;

  bool get isEnabled => _enabled;

  Future<void> init() async {
    final options = AppConfig.firebaseOptions;
    if (options == null) {
      _enabled = false;
      return;
    }

    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
      final body = message.notification?.body ?? message.data['message'];
      if (body == null || body.toString().trim().isEmpty) {
        return;
      }
      notificationService.showIncomingMessage(
        title: message.notification?.title ?? 'Nuevo mensaje',
        body: body.toString(),
      );
    });

    _tokenRefreshSub =
        FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      final sendToken = _sendDeviceToken;
      final userId = _userId;
      if (sendToken == null || userId == null) {
        return;
      }
      await sendToken(userId: userId, token: token);
    });

    _enabled = true;
  }

  Future<void> bindUser({
    required int userId,
    required SendDeviceToken sendDeviceToken,
  }) async {
    if (!_enabled) {
      return;
    }
    _userId = userId;
    _sendDeviceToken = sendDeviceToken;

    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.trim().isEmpty) {
      return;
    }
    await sendDeviceToken(userId: userId, token: token);
  }

  Future<void> unbindUser() async {
    _userId = null;
    _sendDeviceToken = null;
  }

  Future<void> dispose() async {
    await _foregroundSub?.cancel();
    await _tokenRefreshSub?.cancel();
  }
}
