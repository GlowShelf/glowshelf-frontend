// Anggota 2 - model entitas skincare_products.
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
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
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
