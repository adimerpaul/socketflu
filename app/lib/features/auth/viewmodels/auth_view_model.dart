import 'package:flutter/foundation.dart';

import '../data/auth_api_service.dart';
import '../data/auth_repository.dart';
import '../models/user_session.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository authRepository;
  final Future<void> Function(UserSession) onAuthSuccess;

  AuthViewModel({
    required this.authRepository,
    required this.onAuthSuccess,
  });

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> login({
    required String username,
    required String password,
  }) async {
    await _authenticate(
      action: () => authRepository.login(username: username, password: password),
    );
  }

  Future<void> register({
    required String username,
    required String password,
  }) async {
    await _authenticate(
      action: () => authRepository.register(username: username, password: password),
    );
  }

  Future<void> _authenticate({
    required Future<UserSession> Function() action,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final session = await action();
      await onAuthSuccess(session);
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
