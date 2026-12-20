// Anggota 1 - Dio client, interceptor Bearer token, dan pemetaan error API.
import 'package:dio/dio.dart';
import 'api_config.dart';

/// Error terstandardisasi yang dilempar service ke provider/UI.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.details = const <String>[],
    this.isNetwork = false,
  });

  final String message;
  final int? statusCode;
  final List<String> details;
  final bool isNetwork;

  @override
  String toString() => message;
}

class DioClient {
  DioClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        sendTimeout: ApiConfig.sendTimeout,
        headers: const <String, dynamic>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final String? token = _token;

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }

          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(_mapError(error));
        },
      ),
    );
  }

  late final Dio dio;

  String? _token;

  // Mengatur JWT untuk seluruh request berikutnya.
  void setToken(String? token) {
    _token = token;
  }

  // Mengubah error Dio menjadi error yang mudah ditampilkan.
  DioException _mapError(DioException error) {
    final response = error.response;
    final rawData = response?.data;

    final body = rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : <String, dynamic>{};

    String message = 'Terjadi kesalahan. Silakan coba lagi.';
    List<String> details = const <String>[];

    if (response != null) {
      message = body['message']?.toString() ??
          'Request gagal (${response.statusCode})';

      final rawErrors = body['errors'];

      if (rawErrors is List) {
        details = rawErrors.map((item) => item.toString()).toList();
      }

      if (response.statusCode == 401) {
        message = body['message']?.toString() ??
            'Sesi berakhir. Silakan login ulang.';
      } else if (response.statusCode == 429) {
        message = body['message']?.toString() ??
            'Terlalu banyak percobaan.';
      }

      return DioException(
        requestOptions: error.requestOptions,
        response: response,
        type: error.type,
        error: ApiException(
          message,
          statusCode: response.statusCode,
          details: details,
        ),
      );
    }

    final bool isTimeout =
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;

    final bool isConnection =
        error.type == DioExceptionType.connectionError;

    if (isTimeout || isConnection) {
      return DioException(
        requestOptions: error.requestOptions,
        type: error.type,
        error: const ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
          isNetwork: true,
        ),
      );
    }

    return DioException(
      requestOptions: error.requestOptions,
      type: error.type,
      error: ApiException(message),
    );
  }
}