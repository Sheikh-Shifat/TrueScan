import '../../models/product_item.dart';
import '../../models/shop_summary.dart';
import '../network/api_client.dart';

/// Contract for shop inventory, expiry alerts, supply-chain tracking, and KPIs.
///
/// TODO(supabase): Connect to Supabase `inventory_items`, `expiry_alerts`, and `tracking_events`.
abstract class InventoryRepository {
  Future<Result<ShopSummary>> getShopSummary({bool forceRefresh = false});

  Future<Result<List<AttentionAlert>>> getAttentionAlerts({
    bool forceRefresh = false,
  });

  Future<Result<List<ProductItem>>> getInventoryItems({
    bool forceRefresh = false,
  });

  Future<Result<List<StockHistoryEntry>>> getStockHistory({
    bool forceRefresh = false,
  });

  Future<Result<ProductItem>> addProduct({
    required String name,
    required String brand,
    required String category,
    required String barcode,
    required int quantity,
    required String expiryDateLabel,
  });

  Future<Result<String>> exportInventoryCsv();
}

/// Alias matching the clean service naming convention.
typedef InventoryService = InventoryRepository;
