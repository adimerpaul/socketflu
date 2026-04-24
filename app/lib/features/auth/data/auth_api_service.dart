import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/user_session.dart';

class AuthApiService {
  final String baseUrl;
  final http.Client _client;

  AuthApiService({
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<UserSession> login({
    required String username,
    required String password,
  }) async {
    return _authenticate(
      endpoint: '/api/login',
      username: username,
      password: password,
    );
  }

  Future<UserSession> register({
    required String username,
    required String password,
  }) async {
    return _authenticate(
      endpoint: '/api/register',
      username: username,
      password: password,
    );
  }

  Future<UserSession> _authenticate({
    required String endpoint,
    required String username,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    final data = _parseJson(response.body);
    if (response.statusCode >= 400) {
      throw ApiException(_extractError(data) ?? 'Error de autenticación.');
    }

    final userId = data['userId'];
    final name = data['username'];
    if (userId is! int || name is! String) {
      throw ApiException('Respuesta inválida del servidor.');
    }
    return UserSession(userId: userId, username: name);
  }

  Map<String, dynamic> _parseJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException('Formato de respuesta no soportado.');
  }

  String? _extractError(Map<String, dynamic> data) {
    final error = data['error'];
    return error is String ? error : null;
  }
}

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}
