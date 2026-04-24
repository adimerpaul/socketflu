import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/auth/viewmodels/auth_view_model.dart';
import '../features/chat/data/chat_api_service.dart';
import '../features/chat/data/socket_service.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/chat/viewmodels/chat_view_model.dart';
import '../core/services/background_chat_service.dart';
import '../core/services/notification_service.dart';
import 'viewmodels/app_init_view_model.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final appInitVm = context.watch<AppInitViewModel>();

    if (appInitVm.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final session = appInitVm.session;
    if (session == null) {
      return ChangeNotifierProvider(
        create: (_) => AuthViewModel(
          authRepository: context.read<AuthRepository>(),
          onAuthSuccess: appInitVm.setSession,
        ),
        child: const AuthScreen(),
      );
    }

    return ChangeNotifierProvider(
      create: (_) => ChatViewModel(
        session: session,
        chatApiService: context.read<ChatApiService>(),
        socketService: context.read<SocketService>(),
        backgroundChatService: context.read<BackgroundChatService>(),
        notificationService: context.read<NotificationService>(),
        onLogout: appInitVm.clearSession,
      ),
      child: const ChatScreen(),
    );
  }
}
