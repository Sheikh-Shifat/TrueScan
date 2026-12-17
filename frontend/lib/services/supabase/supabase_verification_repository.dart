import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/scan_record.dart';
import '../contracts/verification_service.dart';
import '../mock/mock_verification_service.dart';
import '../network/api_client.dart';

/// Cache-first [VerificationRepository] backed by Supabase `scan_records`.
///
/// Falls back to [MockVerificationRepository] in guest demo mode or before
/// the schema is provisioned.
class SupabaseVerificationRepository implements VerificationRepository {
  SupabaseVerificationRepository({
    required this._apiClient,
    required this._client,
    required this._fallback,
  });

  final ApiClient _apiClient;
  final SupabaseClient _client;
  final MockVerificationRepository _fallback;

  static const String _prefix = 'supabase:scans:';

  @override
  Future<Result<List<ScanRecord>>> getRecentScans({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.getRecentScans(forceRefresh: forceRefresh);
    }

    final result = await _apiClient.getCachedOrFetch<List<ScanRecord>>(
      cacheKey: '${_prefix}recent:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () async {
        final rows = await _client
            .from('scan_records')
            .select(
              'id, product_name, brand, code, batch_code, mfg_date, '
              'expiry_date, verdict, mode, reported, anomaly_note, '
              'distributor_name, created_at',
            )
            .order('created_at', ascending: false)
            .range(0, 29);

        if (rows.isEmpty) {
          final fallbackRes = await _fallback.getRecentScans();
          return fallbackRes.dataOrNull ?? const [];
        }

        return rows.map(_mapScanRow).toList();
      },
    );

    if (result case ApiFailure<List<ScanRecord>>(staleData: null)) {
      return _fallback.getRecentScans(forceRefresh: forceRefresh);
    }
    return result;
  }

  @override
  Future<Result<ScanRecord>> verifyCode({
    required String code,
    required ScanMode mode,
  }) async {
    final user = _client.auth.currentUser;
    final mockResult = await _fallback.verifyCode(code: code, mode: mode);
    if (user == null || mockResult is! ApiSuccess<ScanRecord>) {
      return mockResult;
    }

    final candidate = mockResult.data;
    final persisted = await _apiClient.mutate<ScanRecord>(
      invalidatePrefixes: const [_prefix],
      action: () async {
        final row = await _client
            .from('scan_records')
            .insert({
              'user_id': user.id,
              'product_name': candidate.productName,
              'brand': candidate.brand,
              'code': candidate.code,
              'batch_code': candidate.batchCode,
              'mfg_date': candidate.mfgDate,
              'expiry_date': candidate.expiryDate,
              'verdict': candidate.verdict.name,
              'mode': candidate.mode.name,
              'reported': candidate.reported,
              'anomaly_note': candidate.anomalyNote,
              'distributor_name': candidate.distributorName,
            })
            .select()
            .single();

        return _mapScanRow(row);
      },
    );

    return persisted is ApiSuccess<ScanRecord> ? persisted : mockResult;
  }

  @override
  Future<Result<ScanRecord>> reportSuspiciousScan({
    required String scanId,
    required String notes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.reportSuspiciousScan(scanId: scanId, notes: notes);
    }

    final res = await _apiClient.mutate<ScanRecord>(
      invalidatePrefixes: const [_prefix],
      action: () async {
        final row = await _client
            .from('scan_records')
            .update({'reported': true, 'anomaly_note': notes})
            .eq('id', scanId)
            .select()
            .single();
        return _mapScanRow(row);
      },
    );

    if (res is ApiFailure<ScanRecord>) {
      return _fallback.reportSuspiciousScan(scanId: scanId, notes: notes);
    }
    return res;
  }

  ScanRecord _mapScanRow(Map<String, dynamic> row) {
    final verdictStr = (row['verdict'] as String?) ?? 'genuine';
    final verdict = ScanVerdict.values.firstWhere(
      (v) => v.name == verdictStr,
      orElse: () => ScanVerdict.genuine,
    );
    final modeStr = (row['mode'] as String?) ?? 'barcode';
    final mode = ScanMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => ScanMode.barcode,
    );

    return ScanRecord(
      id: (row['id'] as String?) ?? '',
      productName: (row['product_name'] as String?) ?? '',
      brand: (row['brand'] as String?) ?? '',
      code: (row['code'] as String?) ?? '',
      batchCode: (row['batch_code'] as String?) ?? '',
      mfgDate: (row['mfg_date'] as String?) ?? '',
      expiryDate: (row['expiry_date'] as String?) ?? '',
      verdict: verdict,
      timeLabel: 'Just now',
      mode: mode,
      reported: (row['reported'] as bool?) ?? false,
      anomalyNote: row['anomaly_note'] as String?,
      distributorName: row['distributor_name'] as String?,
    );
  }
}
