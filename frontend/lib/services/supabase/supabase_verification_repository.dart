import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/scan_record.dart';
import '../contracts/verification_service.dart';
import '../network/api_client.dart';

/// Live [VerificationRepository] backed directly by Supabase Postgres
/// (`public.products` + `public.scan_records`) with Supabase Realtime sync.
class SupabaseVerificationRepository implements VerificationRepository {
  SupabaseVerificationRepository({
    required this._apiClient,
    required this._client,
  });

  final ApiClient _apiClient;
  final SupabaseClient _client;

  static const String _prefix = 'supabase:scans:';

  /// Subscribes to live Supabase Postgres changes on `public.products` so
  /// newly added or updated real/fake records reflect immediately.
  RealtimeChannel subscribeToProductUpdates(VoidCallback onChanged) {
    final channel = _client.channel('public:products:realtime');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (_) {
            _apiClient.cache.invalidatePrefix(_prefix);
            onChanged();
          },
        )
        .subscribe();
    return channel;
  }

  /// Evaluates a live row returned from Supabase `public.products` using
  /// explicit if / else-if / else authenticity conditions:
  /// - REAL: `is_authentic == true` and `status == 'real'`
  /// - FAKE: `is_authentic == false` or `status == 'fake'`
  /// - NOT REGISTERED: no matching row in Postgres
  ScanRecord evaluateProductRow(
    Map<String, dynamic>? row, {
    required String code,
    required ScanMode mode,
  }) {
    final normalizedCode = code.trim();
    final id = 'scn-${DateTime.now().millisecondsSinceEpoch}';

    if (row != null &&
        row['is_authentic'] == true &&
        ((row['status'] as String?)?.toLowerCase() ?? '') == 'real') {
      return ScanRecord(
        id: id,
        productName: (row['product_name'] as String?) ?? 'Verified Product',
        brand: (row['brand'] as String?) ?? 'Registered Manufacturer',
        code: (row['product_code'] as String?) ?? normalizedCode,
        batchCode: (row['batch_code'] as String?) ?? 'VERIFIED',
        mfgDate: (row['mfg_date'] as String?) ?? '—',
        expiryDate: (row['expiry_date'] as String?) ?? '—',
        verdict: ScanVerdict.genuine,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote:
            (row['verification_note'] as String?) ??
            'Authentic product verified in live Supabase Postgres database.',
        distributorName: row['distributor_name'] as String?,
        productDetails: _readProductDetails(row['product_details']),
      );
    } else if (row != null &&
        (row['is_authentic'] == false ||
            ((row['status'] as String?)?.toLowerCase() ?? '') == 'fake')) {
      return ScanRecord(
        id: id,
        productName: (row['product_name'] as String?) ?? 'Counterfeit Product',
        brand: (row['brand'] as String?) ?? 'Flagged Counterfeit',
        code: (row['product_code'] as String?) ?? normalizedCode,
        batchCode: (row['batch_code'] as String?) ?? 'FAKE-ALERT',
        mfgDate: (row['mfg_date'] as String?) ?? '—',
        expiryDate: (row['expiry_date'] as String?) ?? '—',
        verdict: ScanVerdict.suspicious,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote:
            (row['verification_note'] as String?) ??
            'Counterfeit product detected in Supabase Postgres registry.',
        distributorName: row['distributor_name'] as String?,
        productDetails: _readProductDetails(row['product_details']),
      );
    } else {
      return ScanRecord(
        id: id,
        productName: 'Unregistered ${mode.label}',
        brand: 'Not in TrueScan Database',
        code: normalizedCode,
        batchCode: 'NOT-FOUND',
        mfgDate: '—',
        expiryDate: '—',
        verdict: ScanVerdict.notRegistered,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote:
            'Code "$normalizedCode" was not found in the live Supabase Postgres product registry.',
      );
    }
  }

  @override
  Future<Result<List<ScanRecord>>> getRecentScans({
    bool forceRefresh = false,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiSuccess<List<ScanRecord>>(<ScanRecord>[]);
    }

    return _apiClient.getCachedOrFetch<List<ScanRecord>>(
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

        return rows.map(_mapScanRow).toList();
      },
    );
  }

  @override
  Future<Result<ScanRecord>> verifyCode({
    required String code,
    required ScanMode mode,
    bool saveHistory = true,
  }) async {
    final normalized = code.trim();
    if (normalized.isEmpty) {
      return const ApiFailure<ScanRecord>(
        ApiException(message: 'Enter or scan a product code to verify.'),
      );
    }

    try {
      final products = _client
          .from('products')
          .select(
            'product_code, product_name, brand, batch_code, mfg_date, '
            'expiry_date, distributor_name, is_authentic, status, '
            'verification_note, product_details',
          );
      // QR payloads are literal codes. Keep wildcard characters out of ILIKE.
      final matches = normalized.contains(RegExp(r'[%_*\\]'))
          ? products.eq('product_code', normalized)
          : products.ilike('product_code', normalized);
      final productRow = await matches.maybeSingle();

      final evaluated = evaluateProductRow(
        productRow,
        code: normalized,
        mode: mode,
      );

      final user = _client.auth.currentUser;
      if (!saveHistory || user == null) {
        return ApiSuccess<ScanRecord>(evaluated);
      }

      // Persist authenticated user scans to Supabase `public.scan_records`.
      final persisted = await _apiClient.mutate<ScanRecord>(
        invalidatePrefixes: const [_prefix],
        action: () async {
          final row = await _client
              .from('scan_records')
              .insert({
                'user_id': user.id,
                'product_name': evaluated.productName,
                'brand': evaluated.brand,
                'code': evaluated.code,
                'batch_code': evaluated.batchCode,
                'mfg_date': evaluated.mfgDate,
                'expiry_date': evaluated.expiryDate,
                'verdict': evaluated.verdict.name,
                'mode': evaluated.mode.name,
                'reported': evaluated.reported,
                'anomaly_note': evaluated.anomalyNote,
                'distributor_name': evaluated.distributorName,
              })
              .select()
              .single();

          return _mapScanRow(row, productDetails: evaluated.productDetails);
        },
      );

      return persisted is ApiSuccess<ScanRecord>
          ? persisted
          : ApiSuccess<ScanRecord>(evaluated);
    } on PostgrestException catch (e) {
      final isMissingTable =
          e.code == 'PGRST205' ||
          e.code == '42P01' ||
          e.message.toLowerCase().contains('products');
      return ApiFailure<ScanRecord>(
        ApiException(
          message: isMissingTable
              ? 'Supabase table "public.products" is not set up yet. Run database/supabase_schema.sql in Supabase SQL Editor.'
              : 'Supabase verification error: ${e.message}',
          statusCode: int.tryParse(e.code ?? ''),
        ),
      );
    } catch (e) {
      return ApiFailure<ScanRecord>(
        ApiException(message: 'Unable to reach Supabase Postgres: $e'),
      );
    }
  }

  @override
  Future<Result<ScanRecord>> reportSuspiciousScan({
    required String scanId,
    required String notes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiFailure<ScanRecord>(
        ApiException(
          message: 'Sign in to submit counterfeit reports to Supabase.',
          statusCode: 401,
        ),
      );
    }

    return _apiClient.mutate<ScanRecord>(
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
  }

  Map<String, String> _readProductDetails(Object? value) {
    if (value is! Map) return const <String, String>{};
    return Map<String, String>.unmodifiable({
      for (final entry in value.entries)
        if (entry.key is String && entry.value is String)
          (entry.key as String): entry.value as String,
    });
  }

  ScanRecord _mapScanRow(
    Map<String, dynamic> row, {
    Map<String, String> productDetails = const {},
  }) {
    final verdictStr = (row['verdict'] as String?) ?? 'notRegistered';
    final verdict = ScanVerdict.values.firstWhere(
      (v) => v.name == verdictStr,
      orElse: () => ScanVerdict.notRegistered,
    );
    final modeStr = (row['mode'] as String?) ?? 'qrCode';
    final mode = ScanMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => ScanMode.qrCode,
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
      productDetails: productDetails,
    );
  }
}
