import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/product_item.dart';
import '../../models/shop_summary.dart';
import '../contracts/inventory_service.dart';
import '../mock/mock_inventory_service.dart';
import '../network/api_client.dart';

/// Cache-first [InventoryRepository] backed by Supabase `inventory_items` and
/// `stock_history`, falling back gracefully to [MockInventoryRepository] in
/// guest demo mode or before schema setup.
class SupabaseInventoryRepository implements InventoryRepository {
  SupabaseInventoryRepository({
    required this._apiClient,
    required this._client,
    required this._fallback,
  });

  final ApiClient _apiClient;
  final SupabaseClient _client;
  final MockInventoryRepository _fallback;

  static const String _prefix = 'supabase:inventory:';

  @override
  Future<Result<List<ProductItem>>> getInventoryItems({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.getInventoryItems(forceRefresh: forceRefresh);
    }

    final result = await _apiClient.getCachedOrFetch<List<ProductItem>>(
      cacheKey: '${_prefix}items:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () async {
        final rows = await _client
            .from('inventory_items')
            .select(
              'id, name, brand, category, barcode, batch_code, quantity, '
              'reorder_level, mfg_date_label, expiry_date_label, '
              'days_until_expiry, stock_status, is_suspicious, attention_note',
            )
            .order('created_at', ascending: false)
            .range(0, 49);

        if (rows.isEmpty) {
          final mockRes = await _fallback.getInventoryItems();
          return mockRes.dataOrNull ?? const [];
        }

        return rows.map(_mapProductRow).toList();
      },
    );

    if (result case ApiFailure<List<ProductItem>>(staleData: null)) {
      return _fallback.getInventoryItems(forceRefresh: forceRefresh);
    }
    return result;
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
      return _fallback.addProduct(
        name: name,
        brand: brand,
        category: category,
        barcode: barcode,
        quantity: quantity,
        expiryDateLabel: expiryDateLabel,
      );
    }

    final res = await _apiClient.mutate<ProductItem>(
      invalidatePrefixes: const [_prefix],
      action: () async {
        final status = quantity <= 10
            ? StockStatus.lowStock.name
            : StockStatus.healthy.name;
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
              'mfg_date_label': '17 Dec 2026',
              'expiry_date_label': expiryDateLabel,
              'days_until_expiry': 180,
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

    if (res is ApiFailure<ProductItem>) {
      return _fallback.addProduct(
        name: name,
        brand: brand,
        category: category,
        barcode: barcode,
        quantity: quantity,
        expiryDateLabel: expiryDateLabel,
      );
    }
    return res;
  }

  @override
  Future<Result<ShopSummary>> getShopSummary({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.getShopSummary(forceRefresh: forceRefresh);
    }

    final itemsRes = await getInventoryItems(forceRefresh: forceRefresh);
    final items = itemsRes.dataOrNull ?? const [];
    final fallbackRes = await _fallback.getShopSummary(
      forceRefresh: forceRefresh,
    );
    final base = fallbackRes.dataOrNull;
    if (base == null || items.isEmpty) {
      return fallbackRes;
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

    return ApiSuccess<ShopSummary>(
      ShopSummary(
        trustScorePercent: base.trustScorePercent,
        verifiedItemsCount: base.verifiedItemsCount,
        totalItemsCount: totalUnits > 0 ? totalUnits : base.totalItemsCount,
        weeklyTrustDeltaPercent: base.weeklyTrustDeltaPercent,
        scansThisWeek: base.scansThisWeek,
        genuineThisWeek: base.genuineThisWeek,
        flaggedThisWeek: base.flaggedThisWeek,
        weeklyBars: base.weeklyBars,
        digitalStockUnits: totalUnits > 0 ? totalUnits : base.digitalStockUnits,
        totalProductsCount: items.length,
        lowStockCount: lowCount,
        expiryAlertsCount: expiringCount + expiredCount,
        expiringThisWeekCount: expiringCount,
        expiredCount: expiredCount,
        activeReportsCount: base.activeReportsCount,
        newReportUpdatesCount: base.newReportUpdatesCount,
        stockSparkline: base.stockSparkline,
      ),
    );
  }

  @override
  Future<Result<List<AttentionAlert>>> getAttentionAlerts({
    bool forceRefresh = false,
  }) {
    return _fallback.getAttentionAlerts(forceRefresh: forceRefresh);
  }

  @override
  Future<Result<List<StockHistoryEntry>>> getStockHistory({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.getStockHistory(forceRefresh: forceRefresh);
    }

    final result = await _apiClient.getCachedOrFetch<List<StockHistoryEntry>>(
      cacheKey: '${_prefix}history:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () async {
        final rows = await _client
            .from('stock_history')
            .select('id, product_name, delta_label, reason, created_at')
            .order('created_at', ascending: false)
            .range(0, 29);

        if (rows.isEmpty) {
          final fallbackRes = await _fallback.getStockHistory();
          return fallbackRes.dataOrNull ?? const [];
        }

        return rows
            .map(
              (row) => StockHistoryEntry(
                id: row['id'] as String,
                productName: row['product_name'] as String,
                deltaLabel: row['delta_label'] as String,
                reason: row['reason'] as String,
                timeLabel: 'Synced',
              ),
            )
            .toList();
      },
    );

    if (result case ApiFailure<List<StockHistoryEntry>>(staleData: null)) {
      return _fallback.getStockHistory(forceRefresh: forceRefresh);
    }
    return result;
  }

  @override
  Future<Result<String>> exportInventoryCsv() async {
    final itemsRes = await getInventoryItems();
    final items = itemsRes.dataOrNull;
    if (items == null || items.isEmpty) {
      return _fallback.exportInventoryCsv();
    }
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

  ProductItem _mapProductRow(Map<String, dynamic> row) {
    final statusName = (row['stock_status'] as String?) ?? 'healthy';
    final status = StockStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => StockStatus.healthy,
    );
    return ProductItem(
      id: (row['id'] as String?) ?? '',
      name: (row['name'] as String?) ?? '',
      brand: (row['brand'] as String?) ?? '',
      category: (row['category'] as String?) ?? 'Grocery',
      barcode: (row['barcode'] as String?) ?? '',
      batchCode: (row['batch_code'] as String?) ?? '',
      quantity: (row['quantity'] as int?) ?? 0,
      reorderLevel: (row['reorder_level'] as int?) ?? 10,
      mfgDateLabel: (row['mfg_date_label'] as String?) ?? '',
      expiryDateLabel: (row['expiry_date_label'] as String?) ?? '',
      daysUntilExpiry: (row['days_until_expiry'] as int?) ?? 180,
      stockStatus: status,
      isSuspicious: (row['is_suspicious'] as bool?) ?? false,
      attentionNote: row['attention_note'] as String?,
    );
  }
}
