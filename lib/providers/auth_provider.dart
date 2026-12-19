// Anggota 1 - state autentikasi, sesi SharedPreferences, dan logout.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../config/dio_client.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service, this._client);

  final AuthService _service;
  final DioClient _client;

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _error;
  bool _serverDown = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get error => _error;
  bool get serverDown => _serverDown;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<void> restoreSession() async {
    _status = AuthStatus.loading;
    _error = null;
    _serverDown = false;
    notifyListeners();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString(ApiConfig.tokenKey);

    if (token == null || token.isEmpty) {
      await _setUnauthenticated();
      return;
    }

    _client.setToken(token);
    try {
      final UserModel user = await _service.me();
      await _saveSession(token, user);
      _user = user;
      _status = AuthStatus.authenticated;
      notifyListeners();
    } on ApiException catch (error) {
      await _setUnauthenticated(
        message: error.message,
        serverDown: error.isNetwork,
        clear: error.statusCode == 401 || error.isNetwork,
      );
    } catch (_) {
      await _setUnauthenticated(message: 'Gagal memulihkan sesi');
    }
  }

  Future<bool> login(String email, String password) async {
    _status = AuthStatus.loading;
    _error = null;
    _serverDown = false;
    notifyListeners();

    try {
      final AuthResult result = await _service.login(email, password);
      await _saveSession(result.token, result.user);
      _user = result.user;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _error = error.details.isNotEmpty
          ? error.details.join('\n')
          : error.message;
      _serverDown = error.isNetwork;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Terjadi kesalahan. Silakan coba lagi.';
      _serverDown = true;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _service.logout();
    await clearSession();
  }

  Future<void> clearSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(ApiConfig.tokenKey);
    await prefs.remove(ApiConfig.userKey);
    _client.setToken(null);
    _user = null;
    _error = null;
    _serverDown = false;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() {
    if (_error == null && !_serverDown) return;
    _error = null;
    _serverDown = false;
    notifyListeners();
  }

  Future<void> _saveSession(String token, UserModel user) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(ApiConfig.tokenKey, token);
    await prefs.setString(ApiConfig.userKey, jsonEncode(user.toJson()));
    _client.setToken(token);
  }

  Future<void> _setUnauthenticated({
    String? message,
    bool serverDown = false,
    bool clear = false,
  }) async {
    if (clear) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(ApiConfig.tokenKey);
      await prefs.remove(ApiConfig.userKey);
      _client.setToken(null);
    }
    _user = null;
    _error = message;
    _serverDown = serverDown;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
