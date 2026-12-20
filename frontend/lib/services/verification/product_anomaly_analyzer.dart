import '../../models/scan_record.dart';
import '../../models/shop_summary.dart';
import '../contracts/ai_insight_service.dart';

/// Rule-based authenticity note analyzer backed by live Supabase scan records.
class ProductAnomalyAnalyzer implements AiInsightService {
  const ProductAnomalyAnalyzer();

  @override
  Future<String> analyzeScanAnomaly(ScanRecord record) async {
    if (record.anomalyNote != null && record.anomalyNote!.trim().isNotEmpty) {
      return record.anomalyNote!;
    }
    return switch (record.verdict) {
      ScanVerdict.genuine =>
        'Verified REAL in Supabase Postgres · Authentic manufacturer batch.',
      ScanVerdict.suspicious =>
        'FAKE / Counterfeit alert · Do not purchase or stock this batch.',
      ScanVerdict.notRegistered =>
        'Code not found in TrueScan Supabase registry · Verify distributor invoice.',
    };
  }

  @override
  Future<String> generateShopBriefing(ShopSummary summary) async {
    if (summary.scansThisWeek == 0 && summary.totalProductsCount == 0) {
      return 'Connected to live Supabase Postgres. Scan products or add stock to see shop insights.';
    }
    return 'Trust score ${summary.trustScorePercent}% · '
        '${summary.totalProductsCount} products tracked · '
        '${summary.expiryAlertsCount} expiry alerts · '
        '${summary.activeReportsCount} active counterfeit reports.';
  }
}
