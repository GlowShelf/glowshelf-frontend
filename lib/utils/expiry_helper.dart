// Anggota 2 - status kedaluwarsa dan konstanta kategori produk.
import 'package:flutter/material.dart';

enum ExpiryStatus { safe, soon, expired }

class ExpiryHelper {
  static const List<String> categories = <String>[
    'Cleanser',
    'Toner',
    'Serum',
    'Moisturizer',
    'Sunscreen',
    'Mask',
  ];

  static const List<String> usageStatuses = <String>[
    'unopened',
    'opened',
    'finished',
  ];

  /// Aman > 30 hari, Segera Expired <= 30 hari, Expired < 0 hari.
  static ExpiryStatus status(DateTime expiryDate, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime today = DateTime(
      reference.year,
      reference.month,
      reference.day,
    );
    final DateTime expiry = DateTime(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );
    final int days = expiry.difference(today).inDays;

    if (days < 0) return ExpiryStatus.expired;
    if (days <= 30) return ExpiryStatus.soon;
    return ExpiryStatus.safe;
  }
}

extension ExpiryStatusX on ExpiryStatus {
  String get label => switch (this) {
        ExpiryStatus.safe => 'Aman',
        ExpiryStatus.soon => 'Segera Expired',
        ExpiryStatus.expired => 'Expired',
      };

  Color get color => switch (this) {
        ExpiryStatus.safe => Colors.green,
        ExpiryStatus.soon => Colors.orange,
        ExpiryStatus.expired => Colors.red,
      };
}
