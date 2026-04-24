import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app_shell.dart';
import 'app/viewmodels/app_init_view_model.dart';
import 'core/config/app_config.dart';
import 'core/data/local_database_service.dart';
import 'core/services/android_background_permission_service.dart';
import 'core/services/background_chat_service.dart';
import 'core/services/firebase_push_service.dart';
import 'core/services/notification_service.dart';
import 'features/auth/data/auth_api_service.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/chat/data/chat_api_service.dart';
import 'features/chat/data/socket_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.init();

  final notificationService = NotificationService();
  await notificationService.init();
  final firebasePushService =
      FirebasePushService(notificationService: notificationService);
  await firebasePushService.init();

  final androidBackgroundPermissionService =
      AndroidBackgroundPermissionService();
  await androidBackgroundPermissionService.requestBackgroundPermissions();
  final backgroundChatService = BackgroundChatService();
  await backgroundChatService.init(
    defaultSocketBaseUrl: AppConfig.socketBaseUrl,
  );

  final localDatabaseService = LocalDatabaseService();
  await localDatabaseService.init();

  final authApiService = AuthApiService(baseUrl: AppConfig.apiBaseUrl);
  final chatApiService = ChatApiService(baseUrl: AppConfig.apiBaseUrl);
  final authRepository = AuthRepository(
    authApiService: authApiService,
    localDatabaseService: localDatabaseService,
  );
  final socketService = SocketService(
    socketBaseUrl: AppConfig.socketBaseUrl,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: authRepository),
        Provider.value(value: chatApiService),
        Provider.value(value: socketService),
        Provider.value(value: notificationService),
        Provider.value(value: backgroundChatService),
        Provider.value(value: firebasePushService),
        ChangeNotifierProvider(
          create: (_) => AppInitViewModel(
            authRepository: authRepository,
            backgroundChatService: backgroundChatService,
            chatApiService: chatApiService,
            firebasePushService: firebasePushService,
          )..bootstrap(),
        ),
      ],
      child: const SocketFluApp(),
    ),
  );
}

class SocketFluApp extends StatelessWidget {
  const SocketFluApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SocketFlu Chat',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}
