import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/api_service.dart';

class AuthViewModel extends ChangeNotifier {
  final ApiService api;

  final storage = const FlutterSecureStorage();

  static const tokenKey = 'roombook_access_token';

  AuthViewModel(this.api) {
    api.onUnauthorized = clearSession;
    restoreSession();
  }

  int? userId;
  String? username;
  String? error;

  bool loading = false;
  bool initializing = true;

  bool get isLoggedIn => userId != null;

  Future<void> _storageQueue = Future<void>.value();

  Future<void> _storeToken(String? token) {
    final operation = _storageQueue.then<void>((_) async {
      if (token == null) {
        await storage.delete(key: tokenKey);
      } else {
        await storage.write(key: tokenKey, value: token);
      }
    });

    _storageQueue = operation.catchError((Object _) {});

    return operation;
  }

  Future<void> restoreSession() async {
    try {
      final token = await storage.read(key: tokenKey);

      if (token == null || token.isEmpty) return;

      api.token = token;

      final user = await api.me();

      if (api.token != token) return;

      userId = user['id'];
      username = user['login'];
    } catch (_) {
      api.token = null;
      userId = null;
      username = null;

      error = 'Войдите в аккаунт для проверки сессии.';
    } finally {
      initializing = false;
      notifyListeners();
    }
  }

  Future<void> login(String login, String password) async {
    if (loading) return;

    loading = true;
    error = null;
    notifyListeners();

    try {
      await api.login(login, password);

      final user = await api.me();
      final token = api.token;

      if (token == null) {
        throw Exception('Сессия недействительна');
      }

      await _storeToken(token);

      if (api.token != token) return;

      userId = user['id'];
      username = user['login'];
    } catch (e) {
      api.token = null;
      userId = null;
      username = null;

      try {
        await _storeToken(null);
      } catch (_) {}

      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (loading) return;

    loading = true;

    final request = api
        .request('POST', '/auth/logout')
        .then<void>((_) {})
        .catchError((Object _) {});

    api.token = null;
    userId = null;
    username = null;
    error = null;

    notifyListeners();

    try {
      await _storeToken(null);
      await request;
    } catch (_) {
      error = 'Не удалось очистить сохранённую сессию.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void clearSession() {
    api.token = null;
    userId = null;
    username = null;
    error = null;
    loading = false;

    _storeToken(null).catchError((Object _) {});

    notifyListeners();
  }
}
