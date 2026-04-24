import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  int _notificationId = 0;

  Future<void> init({bool requestPermission = true}) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    if (requestPermission) {
      final androidImpl =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    }
  }

  Future<void> showIncomingMessage({
    required String title,
    required String body,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'chat_messages',
        'Chat messages',
        channelDescription: 'Incoming chat messages',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    _notificationId += 1;
    await _plugin.show(_notificationId, title, body, details);
  }
}
