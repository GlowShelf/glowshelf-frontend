// Anggota 2 - CRUD rutinitas skincare (Pagi/AM & Malam/PM) melalui REST API.
import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../config/dio_client.dart';
import '../models/routine.dart';

class RoutineService {
  RoutineService(this._client);

  final DioClient _client;

  Future<List<Routine>> fetchRoutines({String? timeOfDay}) async {
    try {
      final response = await _client.dio.get<dynamic>(
        ApiConfig.routinesEndpoint,
        queryParameters: <String, dynamic>{
          if (timeOfDay != null && timeOfDay.trim().isNotEmpty)
            'time_of_day': timeOfDay.trim().toUpperCase(),
        },
      );
      return _parseRoutines(response.data);
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<Routine> getRoutine(int id) async {
    try {
      final response = await _client.dio.get<dynamic>(
        '${ApiConfig.routinesEndpoint}/$id',
      );
      return _parseSingleRoutine(response.data);
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<Routine> createRoutine(Map<String, dynamic> payload) async {
    try {
      final response = await _client.dio.post<dynamic>(
        ApiConfig.routinesEndpoint,
        data: payload,
      );
      return _parseSingleRoutine(response.data);
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<Routine> updateRoutine(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _client.dio.put<dynamic>(
        '${ApiConfig.routinesEndpoint}/$id',
        data: payload,
      );
      return _parseSingleRoutine(response.data);
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<void> deleteRoutine(int id) async {
    try {
      await _client.dio.delete<dynamic>(
        '${ApiConfig.routinesEndpoint}/$id',
      );
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  static List<Routine> _parseRoutines(Object? value) {
    final Map<String, dynamic> body = _asMap(value);
    final Object? data = body['data'];
    final Object? raw = data is List
        ? data
        : (data is Map ? data['routines'] : body['routines']);

    if (raw is! List) return const <Routine>[];

    return raw
        .whereType<Map>()
        .map((item) => Routine.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Routine _parseSingleRoutine(Object? value) {
    final Map<String, dynamic> body = _asMap(value);
    final Map<String, dynamic> data = _asMap(body['data']);
    final Map<String, dynamic> routineMap = data['routine'] is Map
        ? _asMap(data['routine'])
        : (data.isNotEmpty ? data : body);

    return Routine.fromJson(routineMap);
  }

  static Map<String, dynamic> _asMap(Object? value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  static Object _unwrap(DioException error) {
    final Object? mapped = error.error;
    if (mapped is ApiException) return mapped;
    return const ApiException('Request gagal');
  }
}
