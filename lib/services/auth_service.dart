// Anggota 1 - pemanggil endpoint autentikasi backend.
import 'package:dio/dio.dart';

import '../config/dio_client.dart';
import '../models/user_model.dart';

class AuthResult {
  const AuthResult({
    required this.token,
    required this.user,
  });

  final String token;
  final UserModel user;
}

class AuthService {
  AuthService(this._client);

  final DioClient _client;

  // Login pengguna
  Future<AuthResult> login(String email, String password) async {
    try {
      final response = await _client.dio.post<dynamic>(
        '/auth/login',
        data: <String, dynamic>{
          'email': email,
          'password': password,
        },
      );

      final Map<String, dynamic> body = _asMap(response.data);
      final Map<String, dynamic> data = _asMap(body['data']);

      // Mengambil JWT dari respons backend
      final String token = data['token']?.toString() ?? '';

      // Memastikan token tersedia sebelum session disimpan
      if (token.isEmpty) {
        throw const ApiException(
          'Token tidak ditemukan dari server',
        );
      }

      // Mengambil data pengguna
      final UserModel user = UserModel.fromJson(
        _asMap(data['user']),
      );

      return AuthResult(
        token: token,
        user: user,
      );
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  // Mengambil data pengguna yang sedang login
  Future<UserModel> me() async {
    try {
      final response = await _client.dio.get<dynamic>(
        '/auth/me',
      );

      final Map<String, dynamic> body = _asMap(response.data);
      final Map<String, dynamic> data = _asMap(body['data']);

      return UserModel.fromJson(
        _asMap(data['user']),
      );
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  // Logout pengguna
  Future<void> logout() async {
    try {
      await _client.dio.post<dynamic>(
        '/auth/logout',
      );
    } on DioException catch (_) {
      // Best effort:
      // Session lokal tetap dihapus meskipun backend tidak merespons.
    }
  }

  // Mengubah data respons menjadi Map
  static Map<String, dynamic> _asMap(Object? value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  // Mengubah DioException menjadi ApiException
  static Object _unwrap(DioException error) {
    final Object? mapped = error.error;

    if (mapped is ApiException) {
      return mapped;
    }

    return const ApiException('Request gagal');
  }
}