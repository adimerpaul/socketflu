import '../../../core/data/local_database_service.dart';
import '../models/user_session.dart';
import 'auth_api_service.dart';

class AuthRepository {
  final AuthApiService authApiService;
  final LocalDatabaseService localDatabaseService;

  AuthRepository({
    required this.authApiService,
    required this.localDatabaseService,
  });

  Future<UserSession> login({
    required String username,
    required String password,
  }) async {
    final session = await authApiService.login(
      username: username,
      password: password,
    );
    await localDatabaseService.saveSession(session);
    return session;
  }

  Future<UserSession> register({
    required String username,
    required String password,
  }) async {
    final session = await authApiService.register(
      username: username,
      password: password,
    );
    await localDatabaseService.saveSession(session);
    return session;
  }

  Future<UserSession?> getSavedSession() => localDatabaseService.getSession();

  Future<void> logout() => localDatabaseService.clearSession();
}
