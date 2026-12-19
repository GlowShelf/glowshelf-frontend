// Anggota 2 - CRUD produk & statistik dashboard melalui REST API.
import 'package:dio/dio.dart';

import '../config/dio_client.dart';
import '../models/product_model.dart';

class ProductService {
  ProductService(this._client);

  final DioClient _client;

  Future<List<ProductModel>> fetchProducts({
    String? search,
    String? category,
  }) async {
    try {
      final response = await _client.dio.get<dynamic>(
        '/products',
        queryParameters: <String, dynamic>{
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
          if (category != null && category.isNotEmpty) 'category': category,
        },
      );
      return _parseProducts(response.data);
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<ProductModel> getProduct(int id) async {
    try {
      final response = await _client.dio.get<dynamic>('/products/$id');
      final Map<String, dynamic> body = _asMap(response.data);
      return ProductModel.fromJson(_asMap(_asMap(body['data'])['product']));
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<ProductModel> createProduct(Map<String, dynamic> payload) async {
    try {
      final response = await _client.dio.post<dynamic>(
        '/products',
        data: payload,
      );
      final Map<String, dynamic> body = _asMap(response.data);
      return ProductModel.fromJson(_asMap(_asMap(body['data'])['product']));
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<ProductModel> updateProduct(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _client.dio.put<dynamic>(
        '/products/$id',
        data: payload,
      );
      final Map<String, dynamic> body = _asMap(response.data);
      return ProductModel.fromJson(_asMap(_asMap(body['data'])['product']));
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<void> deleteProduct(int id) async {
    try {
      await _client.dio.delete<dynamic>('/products/$id');
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<Map<String, int>> fetchStats() async {
    try {
      final response = await _client.dio.get<dynamic>('/products/stats');
      final Map<String, dynamic> body = _asMap(response.data);
      final Map<String, dynamic> data = _asMap(body['data']);
      return <String, int>{
        'total': _asInt(data['total']),
        'safe': _asInt(data['safe']),
        'soon': _asInt(data['soon']),
        'expired': _asInt(data['expired']),
      };
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  static List<ProductModel> _parseProducts(Object? value) {
    final Map<String, dynamic> body = _asMap(value);
    final Object? data = body['data'];
    final Object? raw = data is List
        ? data
        : (data is Map ? data['products'] : null);

    if (raw is! List) return const <ProductModel>[];

    return raw
        .whereType<Map>()
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Map<String, dynamic> _asMap(Object? value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static Object _unwrap(DioException error) {
    final Object? mapped = error.error;
    if (mapped is ApiException) return mapped;
    return const ApiException('Request gagal');
  }
}
