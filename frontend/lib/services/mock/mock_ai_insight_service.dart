import '../../models/scan_record.dart';
import '../../models/shop_summary.dart';
import '../contracts/ai_insight_service.dart';

/// Mock AI insight service providing deterministic anomaly notes.
///
/// TODO(ai): Connect to backend anomaly-detection model / Edge Function.
class MockAiInsightService implements AiInsightService {
  const MockAiInsightService();

  @override
  Future<String> analyzeScanAnomaly(ScanRecord record) async {
    await Future<void>.delayed(const Duration(milliseconds: 90));
    return switch (record.verdict) {
      ScanVerdict.genuine =>
        'Supply-chain sequence and batch signature match authorized depot.',
      ScanVerdict.suspicious =>
        record.anomalyNote ??
            'High-risk serial reuse pattern detected across multiple regions.',
      ScanVerdict.notRegistered =>
        'Unrecognized barcode pattern. Request distributor VAT invoice before shelving.',
    };
  }

  @override
  Future<String> generateShopBriefing(ShopSummary summary) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return '${summary.trustScorePercent}% trust score across '
        '${summary.totalProductsCount} products. Prioritize '
        '${summary.expiringThisWeekCount} items expiring this week.';
  }
}
