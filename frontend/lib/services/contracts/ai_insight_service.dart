import '../../models/scan_record.dart';
import '../../models/shop_summary.dart';

/// Contract for AI-powered anomaly detection and shop risk insights.
///
/// TODO(ai): Plug in backend anomaly-detection microservice / Edge Function.
abstract class AiInsightService {
  Future<String> analyzeScanAnomaly(ScanRecord record);

  Future<String> generateShopBriefing(ShopSummary summary);
}
