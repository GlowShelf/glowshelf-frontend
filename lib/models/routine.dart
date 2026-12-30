// Anggota 2 - model entitas rutinitas skincare (Pagi/AM & Malam/PM).
class Routine {
  const Routine({
    required this.id,
    required this.userId,
    required this.productId,
    required this.productName,
    required this.brand,
    required this.category,
    required this.timeOfDay,
    required this.stepOrder,
    this.notes,
    this.productUsageStatus,
    this.productStatus,
    this.productStatusLabel,
    this.productStatusWarning,
    this.productImageUrl,
  });

  final int id;
  final int userId;
  final int productId;
  final String productName;
  final String brand;
  final String category;
  final String timeOfDay;
  final int stepOrder;
  final String? notes;
  final String? productUsageStatus;
  final String? productStatus; // safe | soon | expired | finished (dari backend)
  final String? productStatusLabel;
  final String? productStatusWarning;
  final String? productImageUrl;

  bool get isProductExpired => productStatus == 'expired';
  bool get isProductSoon => productStatus == 'soon';
  bool get isProductFinished =>
      productStatus == 'finished' || productUsageStatus == 'finished';
  bool get hasProductWarning =>
      (productStatusWarning != null && productStatusWarning!.trim().isNotEmpty) ||
      isProductExpired ||
      isProductSoon ||
      isProductFinished;

  factory Routine.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> product = json['product'] is Map
        ? Map<String, dynamic>.from(json['product'] as Map)
        : const <String, dynamic>{};

    final String rawTime =
        (json['time_of_day'] ?? json['timeOfDay'] ?? 'AM')
            .toString()
            .trim()
            .toUpperCase();
    final String normalizedTime = rawTime == 'PM' ? 'PM' : 'AM';

    final String? rawNotes = json['notes']?.toString();
    final String? normalizedNotes =
        (rawNotes == null || rawNotes.trim().isEmpty) ? null : rawNotes.trim();

    String? cleanText(dynamic v) {
      if (v == null) return null;
      final String s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    return Routine(
      id: _asInt(json['id']),
      userId: _asInt(json['user_id'] ?? json['userId']),
      productId: _asInt(json['product_id'] ?? json['productId'] ?? product['id']),
      productName: (json['product_name'] ??
              json['productName'] ??
              product['product_name'] ??
              '')
          .toString(),
      brand: (json['brand'] ?? product['brand'] ?? '').toString(),
      category: (json['category'] ?? product['category'] ?? '').toString(),
      timeOfDay: normalizedTime,
      stepOrder: _asInt(json['step_order'] ?? json['stepOrder'], fallback: 1),
      notes: normalizedNotes,
      productUsageStatus: cleanText(
        json['product_usage_status'] ?? product['usage_status'],
      ),
      productStatus: cleanText(json['product_status']),
      productStatusLabel: cleanText(json['product_status_label']),
      productStatusWarning: cleanText(json['product_status_warning']),
      productImageUrl: cleanText(json['product_image_url'] ?? product['image_url']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'user_id': userId,
        'product_id': productId,
        'product_name': productName,
        'brand': brand,
        'category': category,
        'time_of_day': timeOfDay,
        'step_order': stepOrder,
        'notes': notes,
        'product_usage_status': productUsageStatus,
        'product_status': productStatus,
        'product_status_label': productStatusLabel,
        'product_status_warning': productStatusWarning,
        'product_image_url': productImageUrl,
      };

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
