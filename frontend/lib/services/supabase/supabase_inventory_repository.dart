import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/product_item.dart';
import '../../models/shop_summary.dart';
import '../contracts/inventory_service.dart';
import '../network/api_client.dart';

/// Live [InventoryRepository] backed strictly by Supabase `inventory_items`,
/// `scan_records`, and `stock_history` (no local mock database fallback).
class SupabaseInventoryRepository implements InventoryRepository {
  SupabaseInventoryRepository({
    required this._apiClient,
    required this._client,
  });

  final ApiClient _apiClient;
  final SupabaseClient _client;

  static const String _prefix = 'supabase:inventory:';

  static const ShopSummary emptySummary = ShopSummary(
    trustScorePercent: 100,
    verifiedItemsCount: 0,
    totalItemsCount: 0,
    weeklyTrustDeltaPercent: 0,
    scansThisWeek: 0,
    genuineThisWeek: 0,
    flaggedThisWeek: 0,
    weeklyBars: [
      DayScanStat(dayLabel: 'Mon', genuineCount: 0, flaggedCount: 0),
      DayScanStat(dayLabel: 'Tue', genuineCount: 0, flaggedCount: 0),
      DayScanStat(dayLabel: 'Wed', genuineCount: 0, flaggedCount: 0),
      DayScanStat(dayLabel: 'Thu', genuineCount: 0, flaggedCount: 0),
      DayScanStat(dayLabel: 'Fri', genuineCount: 0, flaggedCount: 0),
      DayScanStat(dayLabel: 'Sat', genuineCount: 0, flaggedCount: 0),
      DayScanStat(dayLabel: 'Sun', genuineCount: 0, flaggedCount: 0),
    ],
    digitalStockUnits: 0,
    totalProductsCount: 0,
    lowStockCount: 0,
    expiryAlertsCount: 0,
    expiringThisWeekCount: 0,
    expiredCount: 0,
    activeReportsCount: 0,
    newReportUpdatesCount: 0,
    stockSparkline: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  );

  @override
  Future<Result<List<ProductItem>>> getInventoryItems({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiSuccess<List<ProductItem>>(<ProductItem>[]);
    }

    final result = await _apiClient.getCachedOrFetch<PostgrestList>(
      cacheKey: '${_prefix}items:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () => _client
          .from('inventory_items')
          .select(
            'id, name, brand, category, barcode, batch_code, quantity, '
            'reorder_level, mfg_date_label, expiry_date_label, '
            'is_suspicious, attention_note',
          )
          .order('created_at', ascending: false)
          .range(0, 49),
    );
    final today = DateTime.now();
    List<ProductItem> mapRows(PostgrestList rows) =>
        rows.map((row) => _mapProductRow(row, today: today)).toList();

    return switch (result) {
      ApiSuccess(data: final rows, :final fromCache) => ApiSuccess(
        mapRows(rows),
        fromCache: fromCache,
      ),
      ApiFailure(:final error, :final staleData) => ApiFailure(
        error,
        staleData: staleData == null ? null : mapRows(staleData),
      ),
    };
  }

  @override
  Future<Result<ProductItem>> addProduct({
    required String name,
    required String brand,
    required String category,
    required String barcode,
    required int quantity,
    required String expiryDateLabel,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiFailure<ProductItem>(
        ApiException(
          message: 'Sign in as Retailer to add products to Supabase stock.',
          statusCode: 401,
        ),
      );
    }

    final expiry = expiryDateLabel.trim();
    final days = ProductItem.calculateDaysUntilExpiry(expiry);
    if (expiry.isNotEmpty && days == null) {
      return const ApiFailure<ProductItem>(
        ApiException(message: 'Enter a valid expiry date (YYYY-MM-DD).'),
      );
    }

    return _apiClient.mutate<ProductItem>(
      invalidatePrefixes: const [_prefix],
      action: () async {
        final status = ProductItem.calculateStockStatus(
          days,
          quantity,
          10,
        ).name;
        final inserted = await _client
            .from('inventory_items')
            .insert({
              'owner_id': user.id,
              'name': name.trim(),
              'brand': brand.trim(),
              'category': category.trim(),
              'barcode': barcode.trim(),
              'batch_code': 'TS-${DateTime.now().millisecond}A',
              'quantity': quantity,
              'reorder_level': 10,
              'mfg_date_label': 'Today',
              'expiry_date_label': expiry,
              // The legacy integer is non-nullable. Reads use the date label.
              'days_until_expiry': days ?? 0,
              'stock_status': status,
            })
            .select()
            .single();

        await _client.from('stock_history').insert({
          'owner_id': user.id,
          'product_name': name.trim(),
          'delta_label': '+$quantity units',
          'reason': 'Added to Supabase digital stock',
        });

        return _mapProductRow(inserted);
      },
    );
  }

  @override
  Future<Result<ShopSummary>> getShopSummary({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiSuccess<ShopSummary>(emptySummary);
    }

    final itemsRes = await getInventoryItems(forceRefresh: forceRefresh);
    final items = itemsRes.dataOrNull ?? const <ProductItem>[];

    List<dynamic> scanRows = const [];
    try {
      scanRows = await _client
          .from('scan_records')
          .select('verdict, reported')
          .order('created_at', ascending: false)
          .range(0, 99);
    } catch (_) {
      scanRows = const [];
    }

    final totalUnits = items.fold<int>(0, (sum, item) => sum + item.quantity);
    final lowCount = items
        .where((item) => item.stockStatus == StockStatus.lowStock)
        .length;
    final expiringCount = items
        .where((item) => item.stockStatus == StockStatus.expiringSoon)
        .length;
    final expiredCount = items
        .where((item) => item.stockStatus == StockStatus.expired)
        .length;
    final suspiciousStock = items.where((item) => item.isSuspicious).length;

    final totalScans = scanRows.length;
    final genuineScans = scanRows
        .where((r) => (r as Map<String, dynamic>)['verdict'] == 'genuine')
        .length;
    final flaggedScans = totalScans - genuineScans;
    final reportedCount = scanRows
        .where((r) => (r as Map<String, dynamic>)['reported'] == true)
        .length;

    final trustPercent = totalScans == 0
        ? (suspiciousStock == 0 ? 100 : 80)
        : ((genuineScans / totalScans) * 100).round().clamp(0, 100);

    final sparkline = items.isEmpty
        ? emptySummary.stockSparkline
        : items
              .take(8)
              .map((i) => (i.quantity / (totalUnits == 0 ? 1 : totalUnits)))
              .toList();

    return ApiSuccess<ShopSummary>(
      ShopSummary(
        trustScorePercent: trustPercent,
        verifiedItemsCount: genuineScans,
        totalItemsCount: totalUnits,
        weeklyTrustDeltaPercent: 0,
        scansThisWeek: totalScans,
        genuineThisWeek: genuineScans,
        flaggedThisWeek: flaggedScans,
        weeklyBars: emptySummary.weeklyBars,
        digitalStockUnits: totalUnits,
        totalProductsCount: items.length,
        lowStockCount: lowCount,
        expiryAlertsCount: expiringCount + expiredCount,
        expiringThisWeekCount: expiringCount,
        expiredCount: expiredCount,
        activeReportsCount: reportedCount,
        newReportUpdatesCount: reportedCount,
        stockSparkline: sparkline,
      ),
    );
  }

  @override
  Future<Result<List<AttentionAlert>>> getAttentionAlerts({
    bool forceRefresh = false,
  }) async {
    final itemsRes = await getInventoryItems(forceRefresh: forceRefresh);
    final items = itemsRes.dataOrNull ?? const <ProductItem>[];

    final alerts = <AttentionAlert>[];
    for (final item in items) {
      if (item.isSuspicious) {
        alerts.add(
          AttentionAlert(
            id: 'alt-sus-${item.id}',
            productName: item.name,
            badgeLabel: 'Suspicious',
            message:
                item.attentionNote ??
                'Flagged in Supabase inventory for authenticity review.',
            severity: AttentionSeverity.suspiciousWarning,
          ),
        );
      } else if (item.stockStatus == StockStatus.expired ||
          item.stockStatus == StockStatus.expiringSoon) {
        alerts.add(
          AttentionAlert(
            id: 'alt-exp-${item.id}',
            productName: item.name,
            badgeLabel: item.stockStatus == StockStatus.expired
                ? 'Expired'
                : 'Expiring soon',
            message: 'Expiry date: ${item.expiryDateLabel}',
            severity: AttentionSeverity.expiryDanger,
          ),
        );
      }
    }

    return ApiSuccess<List<AttentionAlert>>(alerts);
  }

  @override
  Future<Result<List<StockHistoryEntry>>> getStockHistory({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiSuccess<List<StockHistoryEntry>>(<StockHistoryEntry>[]);
    }

    return _apiClient.getCachedOrFetch<List<StockHistoryEntry>>(
      cacheKey: '${_prefix}history:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () async {
        final rows = await _client
            .from('stock_history')
            .select('id, product_name, delta_label, reason, created_at')
            .order('created_at', ascending: false)
            .range(0, 29);

        return rows
            .map(
              (row) => StockHistoryEntry(
                id: (row['id'] as String?) ?? '',
                productName: (row['product_name'] as String?) ?? '',
                deltaLabel: (row['delta_label'] as String?) ?? '',
                reason: (row['reason'] as String?) ?? '',
                timeLabel: 'Synced',
              ),
            )
            .toList();
      },
    );
  }

  @override
  Future<Result<String>> exportInventoryCsv() async {
    final itemsRes = await getInventoryItems();
    final items = itemsRes.dataOrNull ?? const <ProductItem>[];
    final buffer = StringBuffer(
      'Name,Brand,Barcode,Batch,Quantity,Expiry,Status\n',
    );
    for (final item in items) {
      buffer.writeln(
        '"${item.name}","${item.brand}",${item.barcode},${item.batchCode},'
        '${item.quantity},"${item.expiryDateLabel}",${item.stockStatus.name}',
      );
    }
    return ApiSuccess<String>(buffer.toString());
  }

  ProductItem _mapProductRow(Map<String, dynamic> row, {DateTime? today}) {
    final expiry = (row['expiry_date_label'] as String?) ?? '';
    final days = ProductItem.calculateDaysUntilExpiry(expiry, today: today);
    final quantity = (row['quantity'] as int?) ?? 0;
    final reorderLevel = (row['reorder_level'] as int?) ?? 10;
    return ProductItem(
      id: (row['id'] as String?) ?? '',
      name: (row['name'] as String?) ?? '',
      brand: (row['brand'] as String?) ?? '',
      category: (row['category'] as String?) ?? 'Grocery',
      barcode: (row['barcode'] as String?) ?? '',
      batchCode: (row['batch_code'] as String?) ?? '',
      quantity: quantity,
      reorderLevel: reorderLevel,
      mfgDateLabel: (row['mfg_date_label'] as String?) ?? '',
      expiryDateLabel: (row['expiry_date_label'] as String?) ?? '',
      daysUntilExpiry: days,
      stockStatus: ProductItem.calculateStockStatus(
        days,
        quantity,
        reorderLevel,
      ),
      isSuspicious: (row['is_suspicious'] as bool?) ?? false,
      attentionNote: row['attention_note'] as String?,
    );
  }
}
