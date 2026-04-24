import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/models/user_session.dart';

class SessionPrefsService {
  static const _userIdKey = 'session_user_id';
  static const _usernameKey = 'session_username';
  static const _socketUrlKey = 'socket_base_url';

  Future<void> saveSession(UserSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_userIdKey, session.userId);
    await prefs.setString(_usernameKey, session.username);
  }

  Future<UserSession?> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_userIdKey);
    final username = prefs.getString(_usernameKey);
    if (userId == null || username == null || username.isEmpty) {
      return null;
    }
    return UserSession(userId: userId, username: username);
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
    await prefs.remove(_usernameKey);
  }

  Future<void> saveSocketBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_socketUrlKey, url);
  }

  Future<String?> getSocketBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_socketUrlKey);
  }
}
