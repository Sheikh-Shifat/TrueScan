import 'package:flutter/foundation.dart';

/// Daily bar chart point for "Scans this week".
@immutable
class DayScanStat {
  const DayScanStat({
    required this.dayLabel,
    required this.genuineCount,
    required this.flaggedCount,
    this.isHighlighted = false,
  });

  final String dayLabel;
  final int genuineCount;
  final int flaggedCount;
  final bool isHighlighted;

  int get totalCount => genuineCount + flaggedCount;
}

/// Severity for "Needs attention" highlight cards on Home.
enum AttentionSeverity { expiryDanger, suspiciousWarning }

/// Actionable item shown in the "Needs attention" section.
@immutable
class AttentionAlert {
  const AttentionAlert({
    required this.id,
    required this.productName,
    required this.message,
    required this.badgeLabel,
    required this.severity,
    this.productId,
  });

  final String id;
  final String productName;
  final String message;
  final String badgeLabel;
  final AttentionSeverity severity;
  final String? productId;
}

/// Aggregated shop KPIs rendered across Home and Shop Tools.
@immutable
class ShopSummary {
  const ShopSummary({
    required this.trustScorePercent,
    required this.verifiedItemsCount,
    required this.totalItemsCount,
    required this.weeklyTrustDeltaPercent,
    required this.scansThisWeek,
    required this.genuineThisWeek,
    required this.flaggedThisWeek,
    required this.weeklyBars,
    required this.digitalStockUnits,
    required this.totalProductsCount,
    required this.lowStockCount,
    required this.expiryAlertsCount,
    required this.expiringThisWeekCount,
    required this.expiredCount,
    required this.activeReportsCount,
    required this.newReportUpdatesCount,
    required this.stockSparkline,
  });

  final int trustScorePercent;
  final int verifiedItemsCount;
  final int totalItemsCount;
  final int weeklyTrustDeltaPercent;
  final int scansThisWeek;
  final int genuineThisWeek;
  final int flaggedThisWeek;
  final List<DayScanStat> weeklyBars;
  final int digitalStockUnits;
  final int totalProductsCount;
  final int lowStockCount;
  final int expiryAlertsCount;
  final int expiringThisWeekCount;
  final int expiredCount;
  final int activeReportsCount;
  final int newReportUpdatesCount;
  final List<double> stockSparkline;
}
