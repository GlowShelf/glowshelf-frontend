// Anggota 1 - state autentikasi, sesi SharedPreferences, dan logout.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../config/dio_client.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
}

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

  bool get isAuthenticated =>
      _status == AuthStatus.authenticated;

  // Memulihkan session ketika aplikasi dibuka.
  Future<void> restoreSession() async {
    _status = AuthStatus.loading;
    _error = null;
    _serverDown = false;
    notifyListeners();

    try {
      final SharedPreferences prefs =
          await SharedPreferences.getInstance();

      final String? token =
          prefs.getString(ApiConfig.tokenKey);

      if (token == null || token.isEmpty) {
        await _setUnauthenticated();
        return;
      }

      // Memasang token agar Dio mengirim Authorization Bearer.
      _client.setToken(token);

      try {
        // Memeriksa token melalui backend.
        final UserModel user = await _service.me();

        await _saveSession(token, user);

        _user = user;
        _status = AuthStatus.authenticated;
        _error = null;
        _serverDown = false;
        notifyListeners();
      } on ApiException catch (error) {
        if (error.statusCode == 401) {
          // Token tidak valid atau sudah kedaluwarsa.
          await _setUnauthenticated(
            message: error.message,
            clear: true,
          );
          return;
        }

        if (error.isNetwork) {
          // Server tidak tersedia: coba gunakan data lokal.
          final UserModel? cachedUser = _getCachedUser(prefs);

          if (cachedUser != null) {
            _user = cachedUser;
            _status = AuthStatus.authenticated;
          } else {
            _user = null;
            _status = AuthStatus.unauthenticated;
          }

          _error = error.message;
          _serverDown = true;
          notifyListeners();
          return;
        }

        // Error selain 401 dan gangguan jaringan.
        _user = null;
        _status = AuthStatus.unauthenticated;
        _error = error.message;
        notifyListeners();
      }
    } catch (_) {
      await _setUnauthenticated(
        message: 'Gagal memulihkan sesi',
      );
    }
  }

  // Login pengguna.
  Future<bool> login(String email, String password) async {
    _status = AuthStatus.loading;
    _error = null;
    _serverDown = false;
    notifyListeners();

    try {
      final AuthResult result =
          await _service.login(email, password);

      await _saveSession(result.token, result.user);

      _user = result.user;
      _status = AuthStatus.authenticated;
      _error = null;
      _serverDown = false;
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
      _serverDown = false;
      _status = AuthStatus.unauthenticated;

      notifyListeners();
      return false;
    }
  }

  // Logout pengguna.
  Future<void> logout() async {
    await _service.logout();
    await clearSession();
  }

  // Menghapus session lokal.
  Future<void> clearSession() async {
    final SharedPreferences prefs =
        await SharedPreferences.getInstance();

    await prefs.remove(ApiConfig.tokenKey);
    await prefs.remove(ApiConfig.userKey);

    _client.setToken(null);

    _user = null;
    _error = null;
    _serverDown = false;
    _status = AuthStatus.unauthenticated;

    notifyListeners();
  }

  // Menghapus pesan error dari tampilan.
  void clearError() {
    if (_error == null && !_serverDown) return;

    _error = null;
    _serverDown = false;

    notifyListeners();
  }

  // Menyimpan token dan data pengguna.
  Future<void> _saveSession(
    String token,
    UserModel user,
  ) async {
    final SharedPreferences prefs =
        await SharedPreferences.getInstance();

    await prefs.setString(
      ApiConfig.tokenKey,
      token,
    );

    await prefs.setString(
      ApiConfig.userKey,
      jsonEncode(user.toJson()),
    );

    _client.setToken(token);
  }

  // Membaca data pengguna dari penyimpanan lokal.
  UserModel? _getCachedUser(SharedPreferences prefs) {
    final String? userJson =
        prefs.getString(ApiConfig.userKey);

    if (userJson == null || userJson.isEmpty) {
      return null;
    }

    try {
      final Object? decoded = jsonDecode(userJson);

      if (decoded is Map<String, dynamic>) {
        return UserModel.fromJson(decoded);
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  // Mengatur status pengguna menjadi belum login.
  Future<void> _setUnauthenticated({
    String? message,
    bool serverDown = false,
    bool clear = false,
  }) async {
    if (clear) {
      final SharedPreferences prefs =
          await SharedPreferences.getInstance();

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