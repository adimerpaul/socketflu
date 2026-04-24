import 'package:flutter/foundation.dart';

import '../../core/services/background_chat_service.dart';
import '../../core/services/firebase_push_service.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/models/user_session.dart';
import '../../features/chat/data/chat_api_service.dart';

class AppInitViewModel extends ChangeNotifier {
  final AuthRepository authRepository;
  final BackgroundChatService backgroundChatService;
  final ChatApiService chatApiService;
  final FirebasePushService firebasePushService;

  AppInitViewModel({
    required this.authRepository,
    required this.backgroundChatService,
    required this.chatApiService,
    required this.firebasePushService,
  });

  bool _isLoading = true;
  UserSession? _session;

  bool get isLoading => _isLoading;
  UserSession? get session => _session;

  Future<void> bootstrap() async {
    _session = await authRepository.getSavedSession();
    if (_session != null) {
      await backgroundChatService.startForSession(_session!);
      await firebasePushService.bindUser(
        userId: _session!.userId,
        sendDeviceToken: ({
          required int userId,
          required String token,
        }) =>
            chatApiService.registerDeviceToken(userId: userId, token: token),
      );
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> setSession(UserSession session) async {
    _session = session;
    await backgroundChatService.startForSession(session);
    await firebasePushService.bindUser(
      userId: session.userId,
      sendDeviceToken: ({
        required int userId,
        required String token,
      }) =>
          chatApiService.registerDeviceToken(userId: userId, token: token),
    );
    notifyListeners();
  }

  Future<void> clearSession() async {
    await backgroundChatService.stop(clearSession: true);
    await firebasePushService.unbindUser();
    await authRepository.logout();
    _session = null;
    notifyListeners();
  }
}
