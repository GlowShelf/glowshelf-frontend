// Anggota 2 - CRUD produk & statistik dashboard melalui REST API.
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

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

  Future<ProductModel> createProduct(
    Map<String, dynamic> payload, {
    XFile? imageFile,
  }) async {
    try {
      final Object requestData = imageFile != null
          ? await _buildMultipartData(payload, imageFile)
          : payload;
      final Options? options = imageFile != null
          ? Options(contentType: Headers.multipartFormDataContentType)
          : null;

      final response = await _client.dio.post<dynamic>(
        '/products',
        data: requestData,
        options: options,
      );
      final Map<String, dynamic> body = _asMap(response.data);
      return ProductModel.fromJson(_asMap(_asMap(body['data'])['product']));
    } on DioException catch (error) {
      throw _unwrap(error);
    }
  }

  Future<ProductModel> updateProduct(
    int id,
    Map<String, dynamic> payload, {
    XFile? imageFile,
  }) async {
    try {
      final Object requestData = imageFile != null
          ? await _buildMultipartData(payload, imageFile)
          : payload;
      final Options? options = imageFile != null
          ? Options(contentType: Headers.multipartFormDataContentType)
          : null;

      final response = await _client.dio.put<dynamic>(
        '/products/$id',
        data: requestData,
        options: options,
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

  static Future<FormData> _buildMultipartData(
    Map<String, dynamic> payload,
    XFile imageFile,
  ) async {
    final Map<String, dynamic> formMap = <String, dynamic>{};
    payload.forEach((key, value) {
      formMap[key] = value == null ? '' : value.toString();
    });

    final Uint8List bytes = await imageFile.readAsBytes();
    final String fileName = imageFile.name.isNotEmpty
        ? imageFile.name
        : 'product_${DateTime.now().millisecondsSinceEpoch}.jpg';

    formMap['image'] = MultipartFile.fromBytes(
      bytes,
      filename: fileName,
      contentType: _inferMediaType(fileName),
    );

    return FormData.fromMap(formMap);
  }

  static DioMediaType _inferMediaType(String fileName) {
    final String lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return DioMediaType('image', 'png');
    if (lower.endsWith('.webp')) return DioMediaType('image', 'webp');
    if (lower.endsWith('.gif')) return DioMediaType('image', 'gif');
    return DioMediaType('image', 'jpeg');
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
