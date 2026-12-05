import '../../models/product_item.dart';
import '../../models/shop_summary.dart';
import '../contracts/inventory_service.dart';
import '../network/api_client.dart';

/// Cache-first mock repository for shop stock, expiry alerts, and tracking.
///
/// TODO(supabase): Connect to Supabase tables & real-time inventory streams.
class MockInventoryRepository implements InventoryRepository {
  MockInventoryRepository({required this._apiClient});

  final ApiClient _apiClient;

  static const String _summaryKey = 'inventory:summary';
  static const String _alertsKey = 'inventory:alerts';
  static const String _itemsKey = 'inventory:items';
  static const String _historyKey = 'inventory:history';

  int _digitalStockUnits = 1248;
  int _totalProductsCount = 42;

  final List<ProductItem> _items = [
    const ProductItem(
      id: 'prd-01',
      name: 'Dudh Bari UHT Milk 1L',
      brand: 'Dudh Bari Dairy',
      category: 'Dairy & Beverages',
      barcode: '890123456003',
      batchCode: 'DB-2026-88A',
      quantity: 14,
      reorderLevel: 20,
      mfgDateLabel: '07 Sep 2026',
      expiryDateLabel: '07 Dec 2026',
      daysUntilExpiry: 2,
      stockStatus: StockStatus.expiringSoon,
      attentionNote: '14 cartons expire in 2 days — move to front shelf.',
      trackingCheckpoints: [
        TrackingCheckpoint(
          stage: 'Factory Bottling',
          location: 'Savar Dairy Plant',
          timestampLabel: '07 Sep · 06:20 AM',
          completed: true,
        ),
        TrackingCheckpoint(
          stage: 'Cold Chain Hub',
          location: 'Gazipur Central Depot',
          timestampLabel: '08 Sep · 09:45 AM',
          completed: true,
        ),
        TrackingCheckpoint(
          stage: 'Distributor Van',
          location: 'Mirpur Route #4',
          timestampLabel: '09 Sep · 02:10 PM',
          completed: true,
        ),
        TrackingCheckpoint(
          stage: 'Your Shop',
          location: 'Rahim General Store',
          timestampLabel: '09 Sep · 04:30 PM',
          completed: true,
        ),
      ],
    ),
    const ProductItem(
      id: 'prd-02',
      name: 'Komol Beauty Cream 50g',
      brand: 'Komol Cosmetics',
      category: 'Personal Care',
      barcode: '890123456002',
      batchCode: 'KM-9921-X',
      quantity: 8,
      reorderLevel: 12,
      mfgDateLabel: '02 Aug 2026',
      expiryDateLabel: '02 Aug 2028',
      daysUntilExpiry: 605,
      stockStatus: StockStatus.lowStock,
      isSuspicious: true,
      attentionNote: 'Quarantined pending counterfeit verification report.',
      trackingCheckpoints: [
        TrackingCheckpoint(
          stage: 'Batch Claimed',
          location: 'Chattogram Warehouse',
          timestampLabel: '18 Nov · 11:00 AM',
          completed: true,
        ),
        TrackingCheckpoint(
          stage: 'Anomaly Flagged',
          location: 'TrueScan Checksum Audit',
          timestampLabel: 'Today · 09:15 AM',
          completed: true,
        ),
      ],
    ),
    const ProductItem(
      id: 'prd-03',
      name: 'Shuddho Soybean Oil 5L',
      brand: 'Shuddho Agro Ltd.',
      category: 'Cooking Essentials',
      barcode: '890123456001',
      batchCode: 'SH-2026-11B',
      quantity: 46,
      reorderLevel: 15,
      mfgDateLabel: '14 Oct 2026',
      expiryDateLabel: '14 Oct 2027',
      daysUntilExpiry: 313,
      stockStatus: StockStatus.healthy,
      trackingCheckpoints: [
        TrackingCheckpoint(
          stage: 'Factory Sealed',
          location: 'Narayanganj Refinery',
          timestampLabel: '14 Oct · 08:15 AM',
          completed: true,
        ),
        TrackingCheckpoint(
          stage: 'Regional Hub',
          location: 'Dhaka North Depot',
          timestampLabel: '16 Oct · 12:30 PM',
          completed: true,
        ),
        TrackingCheckpoint(
          stage: 'Your Shop',
          location: 'Rahim General Store',
          timestampLabel: '17 Oct · 10:42 AM',
          completed: true,
        ),
      ],
    ),
    const ProductItem(
      id: 'prd-04',
      name: 'Deshi Spice Turmeric 200g',
      brand: 'Deshi Foods',
      category: 'Spices & Masala',
      barcode: '890123456019',
      batchCode: 'DS-2025-19C',
      quantity: 5,
      reorderLevel: 18,
      mfgDateLabel: '15 Nov 2025',
      expiryDateLabel: '01 Dec 2026',
      daysUntilExpiry: -4,
      stockStatus: StockStatus.expired,
      attentionNote: 'Expired 4 days ago — remove from shelf.',
    ),
  ];

  final List<StockHistoryEntry> _history = [
    const StockHistoryEntry(
      id: 'hst-1',
      productName: 'Shuddho Soybean Oil 5L',
      deltaLabel: '+24 units',
      reason: 'Verified delivery restock',
      timeLabel: 'Today, 10:42 AM',
    ),
    const StockHistoryEntry(
      id: 'hst-2',
      productName: 'Komol Beauty Cream 50g',
      deltaLabel: '8 quarantined',
      reason: 'Suspicious batch report',
      timeLabel: 'Today, 9:15 AM',
    ),
    const StockHistoryEntry(
      id: 'hst-3',
      productName: 'Dudh Bari UHT Milk 1L',
      deltaLabel: '-6 units',
      reason: 'Morning shelf sales',
      timeLabel: 'Yesterday, 6:30 PM',
    ),
  ];

  @override
  Future<Result<ShopSummary>> getShopSummary({bool forceRefresh = false}) {
    return _apiClient.getCachedOrFetch<ShopSummary>(
      cacheKey: _summaryKey,
      forceRefresh: forceRefresh,
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 160));
        return _buildSummary();
      },
    );
  }

  @override
  Future<Result<List<AttentionAlert>>> getAttentionAlerts({
    bool forceRefresh = false,
  }) {
    return _apiClient.getCachedOrFetch<List<AttentionAlert>>(
      cacheKey: _alertsKey,
      forceRefresh: forceRefresh,
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 140));
        return const [
          AttentionAlert(
            id: 'alt-1',
            productName: 'Dudh Bari UHT Milk 1L',
            message: 'Expires in 2 days · 14 cartons left',
            badgeLabel: 'Expiring soon',
            severity: AttentionSeverity.expiryDanger,
            productId: 'prd-01',
          ),
          AttentionAlert(
            id: 'alt-2',
            productName: 'Komol Beauty Cream 50g',
            message: 'Batch checksum flagged · 8 units held',
            badgeLabel: 'Suspicious',
            severity: AttentionSeverity.suspiciousWarning,
            productId: 'prd-02',
          ),
          AttentionAlert(
            id: 'alt-3',
            productName: 'Deshi Spice Turmeric 200g',
            message: 'Expired 4 days ago · remove from rack',
            badgeLabel: 'Expired',
            severity: AttentionSeverity.expiryDanger,
            productId: 'prd-04',
          ),
        ];
      },
    );
  }

  @override
  Future<Result<List<ProductItem>>> getInventoryItems({
    bool forceRefresh = false,
  }) {
    return _apiClient.getCachedOrFetch<List<ProductItem>>(
      cacheKey: _itemsKey,
      forceRefresh: forceRefresh,
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 180));
        return List<ProductItem>.unmodifiable(_items);
      },
    );
  }

  @override
  Future<Result<List<StockHistoryEntry>>> getStockHistory({
    bool forceRefresh = false,
  }) {
    return _apiClient.getCachedOrFetch<List<StockHistoryEntry>>(
      cacheKey: _historyKey,
      forceRefresh: forceRefresh,
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        return List<StockHistoryEntry>.unmodifiable(_history);
      },
    );
  }

  @override
  Future<Result<ProductItem>> addProduct({
    required String name,
    required String brand,
    required String category,
    required String barcode,
    required int quantity,
    required String expiryDateLabel,
  }) {
    return _apiClient.mutate<ProductItem>(
      invalidatePrefixes: const ['inventory:'],
      action: () async {
        await Future<void>.delayed(const Duration(milliseconds: 160));
        final item = ProductItem(
          id: 'prd-${DateTime.now().millisecondsSinceEpoch}',
          name: name,
          brand: brand,
          category: category,
          barcode: barcode,
          batchCode: 'TS-${DateTime.now().millisecond}A',
          quantity: quantity,
          reorderLevel: 10,
          mfgDateLabel: '05 Dec 2026',
          expiryDateLabel: expiryDateLabel,
          daysUntilExpiry: 180,
          stockStatus: quantity <= 10
              ? StockStatus.lowStock
              : StockStatus.healthy,
        );
        _items.insert(0, item);
        _digitalStockUnits += quantity;
        _totalProductsCount += 1;
        _history.insert(
          0,
          StockHistoryEntry(
            id: 'hst-${DateTime.now().millisecondsSinceEpoch}',
            productName: name,
            deltaLabel: '+$quantity units',
            reason: 'Added manually to digital stock',
            timeLabel: 'Just now',
          ),
        );
        return item;
      },
    );
  }

  @override
  Future<Result<String>> exportInventoryCsv() async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final buffer = StringBuffer(
      'Name,Brand,Barcode,Batch,Quantity,Expiry,Status\n',
    );
    for (final item in _items) {
      buffer.writeln(
        '"${item.name}","${item.brand}",${item.barcode},${item.batchCode},${item.quantity},"${item.expiryDateLabel}",${item.stockStatus.name}',
      );
    }
    return ApiSuccess<String>(buffer.toString());
  }

  ShopSummary _buildSummary() {
    return ShopSummary(
      trustScorePercent: 95,
      verifiedItemsCount: 1186,
      totalItemsCount: _digitalStockUnits,
      weeklyTrustDeltaPercent: 4,
      scansThisWeek: 42,
      genuineThisWeek: 39,
      flaggedThisWeek: 3,
      weeklyBars: const [
        DayScanStat(dayLabel: 'Sat', genuineCount: 5, flaggedCount: 0),
        DayScanStat(dayLabel: 'Sun', genuineCount: 9, flaggedCount: 1),
        DayScanStat(dayLabel: 'Mon', genuineCount: 4, flaggedCount: 0),
        DayScanStat(dayLabel: 'Tue', genuineCount: 10, flaggedCount: 1),
        DayScanStat(dayLabel: 'Wed', genuineCount: 6, flaggedCount: 0),
        DayScanStat(
          dayLabel: 'Thu',
          genuineCount: 11,
          flaggedCount: 1,
          isHighlighted: true,
        ),
        DayScanStat(dayLabel: 'Fri', genuineCount: 3, flaggedCount: 0),
      ],
      digitalStockUnits: _digitalStockUnits,
      totalProductsCount: _totalProductsCount,
      lowStockCount: 6,
      expiryAlertsCount: 18,
      expiringThisWeekCount: 6,
      expiredCount: 2,
      activeReportsCount: 2,
      newReportUpdatesCount: 1,
      stockSparkline: const [0.18, 0.25, 0.22, 0.48, 0.42, 0.72, 0.65, 0.94],
    );
  }
}
