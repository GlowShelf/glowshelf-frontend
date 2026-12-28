// Anggota 2 - state produk: tampil, CRUD, dan statistik dashboard.
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../config/dio_client.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider(this._service);

  final ProductService _service;

  List<ProductModel> _items = <ProductModel>[];
  bool _loading = false;
  bool _statsLoading = false;
  String? _error;
  String? _mutationError;
  String _lastSearch = '';
  String? _lastCategory;
  Map<String, int> _stats = <String, int>{
    'total': 0,
    'safe': 0,
    'soon': 0,
    'expired': 0,
  };

  List<ProductModel> get items => List<ProductModel>.unmodifiable(_items);
  bool get loading => _loading;
  bool get statsLoading => _statsLoading;
  String? get error => _error;
  String? get mutationError => _mutationError;
  Map<String, int> get stats => Map<String, int>.unmodifiable(_stats);

  Future<void> loadProducts({
    String? search,
    String? category,
    bool silent = false,
  }) async {
    _lastSearch = search?.trim() ?? '';
    _lastCategory = (category != null && category.isNotEmpty) ? category : null;

    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      _items = await _service.fetchProducts(
        search: _lastSearch,
        category: _lastCategory,
      );
      _error = null;
    } on ApiException catch (error) {
      _error = error.message;
      if (!silent) {
        _items = <ProductModel>[];
      }
    } catch (_) {
      _error = 'Gagal memuat produk';
      if (!silent) {
        _items = <ProductModel>[];
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<ProductModel?> getProduct(int id) async {
    _mutationError = null;
    try {
      return await _service.getProduct(id);
    } on ApiException catch (error) {
      _mutationError = _formatError(error);
      notifyListeners();
      return null;
    } catch (_) {
      _mutationError = 'Gagal memuat detail produk';
      notifyListeners();
      return null;
    }
  }

  Future<bool> createProduct(
    Map<String, dynamic> payload, {
    XFile? imageFile,
  }) {
    return _mutate(() => _service.createProduct(payload, imageFile: imageFile));
  }

  Future<bool> updateProduct(
    int id,
    Map<String, dynamic> payload, {
    XFile? imageFile,
  }) {
    return _mutate(
      () => _service.updateProduct(id, payload, imageFile: imageFile),
    );
  }

  Future<bool> deleteProduct(int id) async {
    _loading = true;
    _mutationError = null;
    notifyListeners();

    try {
      await _service.deleteProduct(id);
      _items = _items.where((item) => item.id != id).toList();
      await _refreshStatsSilently();
      return true;
    } on ApiException catch (error) {
      _mutationError = _formatError(error);
      return false;
    } catch (_) {
      _mutationError = 'Gagal menghapus produk';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadStats({bool silent = false}) async {
    if (!silent) {
      _statsLoading = true;
      _error = null;
      notifyListeners();
    }

    try {
      _stats = await _service.fetchStats();
      _error = null;
    } on ApiException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Gagal memuat statistik produk';
    } finally {
      _statsLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _mutate(Future<ProductModel> Function() action) async {
    _loading = true;
    _mutationError = null;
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

      await Future.wait<void>(<Future<void>>[
        _refreshProductsSilently(),
        _refreshStatsSilently(),
      ]);
      return true;
    } on ApiException catch (error) {
      _mutationError = _formatError(error);
      return false;
    } catch (_) {
      _mutationError = 'Gagal menyimpan produk';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshProductsSilently() async {
    try {
      _items = await _service.fetchProducts(
        search: _lastSearch,
        category: _lastCategory,
      );
    } catch (_) {
      // Abaikan jika refresh latar belakang gagal; daftar lokal sudah diperbarui.
    }
  }

  Future<void> _refreshStatsSilently() async {
    try {
      _stats = await _service.fetchStats();
    } catch (_) {
      // Abaikan jika refresh latar belakang gagal.
    }
  }

  static String _formatError(ApiException error) {
    if (error.details.isNotEmpty) {
      return error.details.join('\n');
    }
    return error.message;
  }
}
