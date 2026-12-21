import '../../models/scan_record.dart';
import '../network/api_client.dart';

/// Contract for barcode/QR verification and counterfeit reporting.
///
/// TODO(supabase): Connect to GS1/Supabase verification RPC & counterfeit_reports table.
abstract class VerificationRepository {
  Future<Result<List<ScanRecord>>> getRecentScans({bool forceRefresh = false});

  Future<Result<ScanRecord>> verifyCode({
    required String code,
    required ScanMode mode,
    bool saveHistory = true,
  });

  Future<Result<ScanRecord>> reportSuspiciousScan({
    required String scanId,
    required String notes,
  });
}

/// Alias matching the clean service naming convention.
typedef VerificationService = VerificationRepository;
