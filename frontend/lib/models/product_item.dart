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
  final int daysUntilExpiry;
  final StockStatus stockStatus;
  final bool isSuspicious;
  final String? attentionNote;
  final List<TrackingCheckpoint> trackingCheckpoints;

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
