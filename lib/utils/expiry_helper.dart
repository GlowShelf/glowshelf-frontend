// Anggota 2 - status kedaluwarsa, sisa hari, label pemakaian, dan konstanta kategori produk.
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

  static String usageStatusLabel(String status) {
    return switch (status) {
      'unopened' => 'Belum Dibuka',
      'opened' => 'Dipakai',
      'finished' => 'Habis',
      _ => status,
    };
  }

  static int daysRemaining(DateTime expiryDate, {DateTime? now}) {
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
    return expiry.difference(today).inDays;
  }

  static String remainingLabel(DateTime expiryDate, {DateTime? now}) {
    final int days = daysRemaining(expiryDate, now: now);
    if (days < 0) return 'Lewat ${days.abs()} hari';
    if (days == 0) return 'Kedaluwarsa hari ini';
    return '$days hari lagi';
  }

  /// Aman > 30 hari, Segera Expired <= 30 hari, Expired < 0 hari.
  static ExpiryStatus status(DateTime expiryDate, {DateTime? now}) {
    final int days = daysRemaining(expiryDate, now: now);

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
