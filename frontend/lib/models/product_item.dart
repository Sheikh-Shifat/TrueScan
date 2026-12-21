import 'package:flutter/foundation.dart';

/// Inventory health and expiry status for a stocked FMCG item.
enum StockStatus { healthy, lowStock, expiringSoon, expired }

/// Supply-chain checkpoint used in the Product Tracking route modal.
@immutable
class TrackingCheckpoint {
  const TrackingCheckpoint({
    required this.stage,
    required this.location,
    required this.timestampLabel,
    required this.completed,
  });

  final String stage;
  final String location;
  final String timestampLabel;
  final bool completed;
}

/// Represents a stocked FMCG product in the shop's digital inventory.
@immutable
class ProductItem {
  const ProductItem({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.barcode,
    required this.batchCode,
    required this.quantity,
    required this.reorderLevel,
    required this.mfgDateLabel,
    required this.expiryDateLabel,
    required this.daysUntilExpiry,
    required this.stockStatus,
    this.isSuspicious = false,
    this.attentionNote,
    this.trackingCheckpoints = const [],
  });

  final String id;
  final String name;
  final String brand;
  final String category;
  final String barcode;
  final String batchCode;
  final int quantity;
  final int reorderLevel;
  final String mfgDateLabel;
  final String expiryDateLabel;
  final int? daysUntilExpiry;
  final StockStatus stockStatus;
  final bool isSuspicious;
  final String? attentionNote;
  final List<TrackingCheckpoint> trackingCheckpoints;

  static final _isoExpiry = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final _namedExpiry = RegExp(r'^(\d{1,2})\s+([a-z]+)\s+(\d{4})$');
  static const _months = [
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];

  /// Parses ISO calendar dates and the English date labels used in inventory.
  static DateTime? parseExpiryDate(String label) {
    final value = label.trim().toLowerCase();
    final iso = _isoExpiry.firstMatch(value);
    final int year;
    final int month;
    final int day;
    if (iso != null) {
      year = int.parse(iso.group(1)!);
      month = int.parse(iso.group(2)!);
      day = int.parse(iso.group(3)!);
    } else {
      final named = _namedExpiry.firstMatch(value);
      if (named == null) return null;
      final name = named.group(2)!;
      day = int.parse(named.group(1)!);
      month =
          _months.indexWhere(
            (month) => name == month || name == month.substring(0, 3),
          ) +
          1;
      year = int.parse(named.group(3)!);
    }
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final result = DateTime.utc(year, month, day);
    return result.year == year && result.month == month && result.day == day
        ? result
        : null;
  }

  static int? calculateDaysUntilExpiry(String label, {DateTime? today}) {
    final expiry = parseExpiryDate(label);
    if (expiry == null) return null;
    final now = today ?? DateTime.now();
    // Measure calendar days without local daylight-saving offsets.
    return expiry.difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }

  static StockStatus calculateStockStatus(
    int? days,
    int quantity,
    int reorderLevel,
  ) {
    if (days != null && days < 0) return StockStatus.expired;
    if (days != null && days <= 7) return StockStatus.expiringSoon;
    return quantity <= reorderLevel
        ? StockStatus.lowStock
        : StockStatus.healthy;
  }

  String get expiryCountdown {
    final days = daysUntilExpiry;
    if (days == null) return 'Expiry unknown';
    if (days == -1) return 'Expired 1 day ago';
    if (days < 0) return 'Expired ${-days} days ago';
    if (days == 0) return 'Expires today';
    if (days == 1) return '1 day left';
    return '$days days left';
  }

  ProductItem copyWith({
    int? quantity,
    StockStatus? stockStatus,
    bool? isSuspicious,
  }) {
    return ProductItem(
      id: id,
      name: name,
      brand: brand,
      category: category,
      barcode: barcode,
      batchCode: batchCode,
      quantity: quantity ?? this.quantity,
      reorderLevel: reorderLevel,
      mfgDateLabel: mfgDateLabel,
      expiryDateLabel: expiryDateLabel,
      daysUntilExpiry: daysUntilExpiry,
      stockStatus: stockStatus ?? this.stockStatus,
      isSuspicious: isSuspicious ?? this.isSuspicious,
      attentionNote: attentionNote,
      trackingCheckpoints: trackingCheckpoints,
    );
  }
}

/// Stock adjustment history log entry.
@immutable
class StockHistoryEntry {
  const StockHistoryEntry({
    required this.id,
    required this.productName,
    required this.deltaLabel,
    required this.reason,
    required this.timeLabel,
  });

  final String id;
  final String productName;
  final String deltaLabel;
  final String reason;
  final String timeLabel;
}
