import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  String? token;
  void Function()? onUnauthorized;

  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final currentToken = token;

    final headers = {
      'Content-Type': 'application/json',
      if (currentToken != null) 'Authorization': 'Bearer $currentToken',
    };

    final request = http.Request(method, Uri.parse('$baseUrl$path'));

    request.headers.addAll(headers);

    if (body != null) {
      request.body = jsonEncode(body);
    }

    final response = await (() async {
      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    })().timeout(const Duration(seconds: 15));

    if (currentToken != token) {
      throw ApiException(401, 'Сессия изменилась');
    }

    final dynamic data = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    if (response.statusCode == 401 && currentToken != null) {
      onUnauthorized?.call();
    }

    final detail = data is Map ? data['detail'] : null;

    String message = 'Ошибка ${response.statusCode}';

    if (detail is String) {
      message = detail;
    } else if (detail is List) {
      message = detail
          .map((e) {
            final field = e['loc']?.last ?? '';
            return "$field: ${e['msg']}";
          })
          .join('\n');
    }

    throw ApiException(response.statusCode, message);
  }

  Future<void> login(String login, String password) async {
    final data = await request(
      'POST',
      '/auth/login',
      body: {'login': login, 'password': password},
    );

    token = data['access_token'];
  }

  Future<Map<String, dynamic>> me() async {
    final data = await request('GET', '/auth/me');
    return Map<String, dynamic>.from(data);
  }

  Future<void> logout() async {
    try {
      await request('POST', '/auth/logout');
    } finally {
      token = null;
    }
  }
}
