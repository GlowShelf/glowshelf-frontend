// Anggota 2 - model entitas skincare_products.
import '../config/api_config.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    required this.userId,
    required this.productName,
    required this.brand,
    required this.category,
    this.openedDate,
    required this.expiryDate,
    required this.usageStatus,
    this.notes,
    this.imageUrl,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int userId;
  final String productName;
  final String brand;
  final String category;
  final DateTime? openedDate;
  final DateTime expiryDate;
  final String usageStatus;
  final String? notes;
  final String? imageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Meresolve URL lengkap gambar produk.
  /// Jika `imageUrl` diawali `/uploads`, digabung dengan base host server tanpa `/api`.
  String? get resolvedImageUrl {
    final String? raw = imageUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    if (raw.startsWith('/uploads') || raw.startsWith('/')) {
      return '${ApiConfig.baseHost}$raw';
    }
    return '${ApiConfig.baseHost}/$raw';
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final String? rawImage = json['image_url']?.toString().trim();
    return ProductModel(
      id: _asInt(json['id']),
      userId: _asInt(json['user_id']),
      productName: json['product_name']?.toString() ?? '',
      brand: json['brand']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      openedDate: _asDate(json['opened_date']),
      expiryDate: _asDate(json['expiry_date']) ?? DateTime.now(),
      usageStatus: json['usage_status']?.toString() ?? 'unopened',
      notes: json['notes']?.toString(),
      imageUrl: (rawImage == null || rawImage.isEmpty) ? null : rawImage,
      createdAt: _asDate(json['created_at']),
      updatedAt: _asDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'user_id': userId,
        'product_name': productName,
        'brand': brand,
        'category': category,
        'opened_date': _dateOnly(openedDate),
        'expiry_date': _dateOnly(expiryDate),
        'usage_status': usageStatus,
        'notes': notes,
        'image_url': imageUrl,
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  static int _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _asDate(Object? value) {
    if (value == null || value.toString().isEmpty) return null;
    return DateTime.tryParse(value.toString());
  }

  static String? _dateOnly(DateTime? value) {
    if (value == null) return null;
    final String iso = value.toIso8601String();
    return iso.length >= 10 ? iso.substring(0, 10) : iso;
  }
}
