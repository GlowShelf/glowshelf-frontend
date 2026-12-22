// Anggota 2 - state produk: tampil, CRUD, dan statistik dashboard.
import 'package:flutter/foundation.dart';

import '../config/dio_client.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider(this._service);

  final ProductService _service;

  List<ProductModel> _items = <ProductModel>[];
  bool _loading = false;
  String? _error;
  Map<String, int> _stats = <String, int>{
    'total': 0,
    'safe': 0,
    'soon': 0,
    'expired': 0,
  };

  List<ProductModel> get items => List<ProductModel>.unmodifiable(_items);
  bool get loading => _loading;
  String? get error => _error;
  Map<String, int> get stats => Map<String, int>.unmodifiable(_stats);

  Future<void> loadProducts({String? search, String? category}) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _items = await _service.fetchProducts(
        search: search,
        category: category,
      );
    } on ApiException catch (error) {
      _error = error.message;
      _items = <ProductModel>[];
    } catch (_) {
      _error = 'Gagal memuat produk';
      _items = <ProductModel>[];
    }

    _loading = false;
    notifyListeners();
  }

  Future<ProductModel?> getProduct(int id) async {
    try {
      return await _service.getProduct(id);
    } on ApiException catch (error) {
      _error = error.message;
      notifyListeners();
      return null;
    }
  }

  Future<bool> createProduct(Map<String, dynamic> payload) {
    return _mutate(() => _service.createProduct(payload));
  }

  Future<bool> updateProduct(int id, Map<String, dynamic> payload) {
    return _mutate(() => _service.updateProduct(id, payload));
  }

  Future<bool> deleteProduct(int id) async {
    _loading = true;
    notifyListeners();

    try {
      await _service.deleteProduct(id);
      _items = _items.where((item) => item.id != id).toList();
      _error = null;
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

Future<void> loadStats() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _stats = await _service.fetchStats();
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Gagal memuat statistik produk';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> _mutate(Future<ProductModel> Function() action) async {
    _loading = true;
    notifyListeners();

    try {
      final ProductModel saved = await action();
      final int index = _items.indexWhere((item) => item.id == saved.id);
      final List<ProductModel> updated = List<ProductModel>.from(_items);
      if (index == -1) {
        updated.add(saved);
      } else {
        updated[index] = saved;
      }
      _items = updated;
      _error = null;
      return true;
    } on ApiException catch (error) {
      _error = error.message;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
