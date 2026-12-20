// Anggota 1 - konstanta API, timeout, dan kunci penyimpanan sesi.
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
  static const Duration sendTimeout = Duration(seconds: 15);

  static const String tokenKey = 'jwt_token';
  static const String userKey = 'user_json';
  static const String themeKey = 'theme_mode';
}
