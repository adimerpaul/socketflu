import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../auth/data/auth_api_service.dart';

class ChatApiService {
  final String baseUrl;
  final http.Client _client;

  ChatApiService({
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<void> sendToUser({
    required int targetUserId,
    required String message,
  }) async {
    final uri = Uri.parse('$baseUrl/api/send-to-user');
    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'targetUserId': targetUserId,
        'message': message,
      }),
    );

    if (response.statusCode >= 400) {
      final apiError = _extractApiError(response.body);
      throw ApiException(apiError ?? 'No se pudo enviar el mensaje.');
    }
  }

  Future<void> registerDeviceToken({
    required int userId,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl/api/device-token');
    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'token': token,
      }),
    );
    if (response.statusCode >= 400) {
      final apiError = _extractApiError(response.body);
      throw ApiException(apiError ?? 'No se pudo registrar token del dispositivo.');
    }
  }

  String? _extractApiError(String source) {
    try {
      final body = jsonDecode(source);
      if (body is Map<String, dynamic> && body['error'] is String) {
        return body['error'] as String;
      }
      return null;
    } on FormatException {
      return null;
    }
  }
}
