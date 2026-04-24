import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/services/background_chat_service.dart';
import '../../../core/services/notification_service.dart';
import '../../auth/data/auth_api_service.dart';
import '../../auth/models/user_session.dart';
import '../data/chat_api_service.dart';
import '../data/socket_service.dart';
import '../models/chat_message.dart';

class ChatViewModel extends ChangeNotifier {
  final UserSession session;
  final ChatApiService chatApiService;
  final SocketService socketService;
  final BackgroundChatService backgroundChatService;
  final NotificationService notificationService;
  final Future<void> Function() onLogout;

  ChatViewModel({
    required this.session,
    required this.chatApiService,
    required this.socketService,
    required this.backgroundChatService,
    required this.notificationService,
    required this.onLogout,
  });

  final List<ChatMessage> _messages = [];
  bool _isSending = false;
  bool _initialized = false;
  bool _foregroundConnected = false;
  String? _error;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  String? get error => _error;

  void init() {
    if (_initialized) return;
    _initialized = true;
    _connectForegroundSocket();
  }

  Future<void> onLifecycleChanged(AppLifecycleState state) async {
    if (!_initialized) return;

    if (state == AppLifecycleState.resumed) {
      _connectForegroundSocket();
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      socketService.disconnect();
      _foregroundConnected = false;
      await backgroundChatService.startForSession(session);
    }
  }

  Future<void> _connectForegroundSocket() async {
    await backgroundChatService.stop();
    if (_foregroundConnected) return;

    socketService.connect(
      userId: session.userId,
      onPrivateMessage: _onPrivateMessage,
      onError: _setError,
    );
    _foregroundConnected = true;
  }

  Future<void> sendToUser({
    required int targetUserId,
    required String message,
  }) async {
    _isSending = true;
    _error = null;
    notifyListeners();

    try {
      await chatApiService.sendToUser(
        targetUserId: targetUserId,
        message: message,
      );
      _messages.insert(
        0,
        ChatMessage(
          message: message,
          createdAt: DateTime.now(),
          fromMe: true,
        ),
      );
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    socketService.disconnect();
    _foregroundConnected = false;
    await onLogout();
  }

  void _onPrivateMessage(Map<String, dynamic> payload) {
    final message = payload['message']?.toString() ?? '';
    final atRaw = payload['at']?.toString();
    final at = atRaw != null ? DateTime.tryParse(atRaw) : null;

    _messages.insert(
      0,
      ChatMessage(
        message: message,
        createdAt: at ?? DateTime.now(),
        fromMe: false,
      ),
    );
    notificationService.showIncomingMessage(
      title: 'Nuevo mensaje',
      body: message,
    );
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  @override
  void dispose() {
    socketService.disconnect();
    _foregroundConnected = false;
    super.dispose();
  }
}
