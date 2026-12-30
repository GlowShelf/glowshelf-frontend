// Anggota 2 - status kedaluwarsa, sisa hari, label pemakaian, dan konstanta kategori produk.
import 'package:flutter/material.dart';

enum ExpiryStatus { safe, soon, expired }

enum ProductStatusFilter { all, safe, soon, expired }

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
      'unopened' => 'Masih Tersegel',
      'opened' => 'Sudah Dibuka',
      'finished' => 'Sudah Habis',
      _ => status,
    };
  }

  static String greeting(DateTime now) {
    final int hour = now.hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  static String routineTimeLabelForNow(DateTime now) {
    return now.hour >= 4 && now.hour < 16 ? 'AM' : 'PM';
  }

  static String routineTitleForTime(String timeOfDay) {
    return timeOfDay == 'PM' ? 'Rutinitas Malam' : 'Rutinitas Pagi';
  }

  static IconData categoryIcon(String category) {
    return switch (category.toLowerCase()) {
      'cleanser' => Icons.water_drop_outlined,
      'toner' => Icons.blur_on_outlined,
      'serum' => Icons.science_outlined,
      'moisturizer' => Icons.spa_outlined,
      'sunscreen' => Icons.wb_sunny_outlined,
      'mask' => Icons.face_retouching_natural_outlined,
      _ => Icons.inventory_2_outlined,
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

  /// Progress sisa masa pakai (0.0 = habis/expired, 1.0 = masih penuh).
  /// Jika [openedDate] ada: progres dihitung dari opened_date -> expiry_date.
  /// Jika masih tersegel: progres dihitung dari hari ini -> expiry_date dengan
  /// asumsi jendela aman 365 hari (hanya indikator visual).
  static double shelfLifeProgress({
    required DateTime expiryDate,
    DateTime? openedDate,
    DateTime? now,
  }) {
    final DateTime reference = now ?? DateTime.now();
    final DateTime today = DateTime(reference.year, reference.month, reference.day);
    final DateTime expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    final DateTime start = openedDate != null
        ? DateTime(openedDate.year, openedDate.month, openedDate.day)
        : today;

    final int totalDays = expiry.difference(start).inDays;
    final int remainingDays = expiry.difference(today).inDays;

    if (remainingDays <= 0) return 0.0;
    if (totalDays <= 0) return 0.0;
    final double ratio = remainingDays / totalDays;
    if (ratio > 1) return 1.0;
    if (ratio < 0) return 0.0;
    return ratio;
  }

  static String shelfLifeProgressLabel({
    required DateTime expiryDate,
    DateTime? openedDate,
    DateTime? now,
  }) {
    final int days = daysRemaining(expiryDate, now: now);
    if (days < 0) return 'Sudah lewat kedaluwarsa';
    if (openedDate == null) return 'Masih tersegel • $days hari sampai expired';
    return 'Sisa $days hari dari masa pakai';
  }
}

extension ExpiryStatusX on ExpiryStatus {
  String get label => switch (this) {
        ExpiryStatus.safe => 'Aman',
        ExpiryStatus.soon => 'Segera Expired',
        ExpiryStatus.expired => 'Expired',
      };

  String get filterLabel => switch (this) {
        ExpiryStatus.safe => 'Aman',
        ExpiryStatus.soon => 'Segera Expired',
        ExpiryStatus.expired => 'Expired',
      };

  Color get color => switch (this) {
        ExpiryStatus.safe => Colors.green,
        ExpiryStatus.soon => Colors.orange,
        ExpiryStatus.expired => Colors.red,
      };

  IconData get icon => switch (this) {
        ExpiryStatus.safe => Icons.check_circle_outline,
        ExpiryStatus.soon => Icons.warning_amber_rounded,
        ExpiryStatus.expired => Icons.error_outline,
      };
}

extension ProductStatusFilterX on ProductStatusFilter {
  String get label => switch (this) {
        ProductStatusFilter.all => 'Semua',
        ProductStatusFilter.safe => 'Aman',
        ProductStatusFilter.soon => 'Segera Expired',
        ProductStatusFilter.expired => 'Expired',
      };
}
