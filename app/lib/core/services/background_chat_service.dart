import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../features/auth/models/user_session.dart';
import '../data/session_prefs_service.dart';
import 'notification_service.dart';

class BackgroundChatService {
  final FlutterBackgroundService _service = FlutterBackgroundService();
  final SessionPrefsService _prefsService = SessionPrefsService();

  Future<void> init({required String defaultSocketBaseUrl}) async {
    await _prefsService.saveSocketBaseUrl(defaultSocketBaseUrl);

    await _service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        autoStartOnBoot: true,
        isForegroundMode: true,
        initialNotificationTitle: 'SocketFlu activo',
        initialNotificationContent: 'Escuchando mensajes en segundo plano',
        foregroundServiceNotificationId: 4242,
      ),
      iosConfiguration: IosConfiguration(),
    );
  }

  Future<void> startForSession(UserSession session) async {
    await _prefsService.saveSession(session);
    final running = await _service.isRunning();
    if (running) {
      _service.invoke('refresh-session');
      return;
    }
    await _service.startService();
  }

  Future<void> stop({bool clearSession = false}) async {
    if (clearSession) {
      await _prefsService.clearSession();
    }
    _service.invoke('stop-service');
  }
}

@pragma('vm:entry-point')
void _onStart(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  final prefsService = SessionPrefsService();
  final notificationService = NotificationService();
  await notificationService.init(requestPermission: false);

  io.Socket? socket;

  Future<void> connect() async {
    socket?.disconnect();
    socket?.dispose();

    final session = await prefsService.getSession();
    final socketBaseUrl = await prefsService.getSocketBaseUrl();
    if (session == null || socketBaseUrl == null || socketBaseUrl.isEmpty) {
      return;
    }

    final newSocket = io.io(
      socketBaseUrl,
      io.OptionBuilder().setTransports(['websocket']).disableAutoConnect().build(),
    );

    newSocket.onConnect((_) {
      newSocket.emit('register-socket', {'userId': session.userId});
    });

    newSocket.on('private-message', (data) {
      if (data is! Map) return;
      final payload = data.cast<String, dynamic>();
      final message = payload['message']?.toString().trim() ?? '';
      if (message.isEmpty) return;

      notificationService.showIncomingMessage(
        title: 'Nuevo mensaje',
        body: message,
      );
    });

    newSocket.connect();
    socket = newSocket;
  }

  await connect();

  service.on('refresh-session').listen((_) {
    connect();
  });

  service.on('stop-service').listen((_) {
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    service.stopSelf();
  });
}
