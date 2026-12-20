import '../../models/scan_record.dart';
import '../contracts/verification_service.dart';
import '../network/api_client.dart';
import 'mock_profile_service.dart';

/// Cache-first, request-deduplicated mock verification repository.
///
/// TODO(supabase): Connect to GS1 / TrueScan Supabase verification RPC.
class MockVerificationRepository implements VerificationRepository {
  MockVerificationRepository({
    required this._apiClient,
    required this._profileRepository,
  });

  final ApiClient _apiClient;
  final MockProfileRepository _profileRepository;

  static const String _recentCacheKey = 'scans:recent';

  final List<ScanRecord> _scans = [
    const ScanRecord(
      id: 'scn-101',
      productName: 'Shuddho Soybean Oil 5L',
      brand: 'Shuddho Agro Ltd.',
      code: '890123456001',
      batchCode: 'SH-2026-11B',
      mfgDate: '14 Oct 2026',
      expiryDate: '14 Oct 2027',
      verdict: ScanVerdict.genuine,
      timeLabel: '10:42 AM',
      mode: ScanMode.barcode,
      distributorName: 'Dhaka North Authorized Depot',
    ),
    const ScanRecord(
      id: 'scn-102',
      productName: 'Komol Beauty Cream 50g',
      brand: 'Komol Cosmetics',
      code: '890123456002',
      batchCode: 'KM-9921-X',
      mfgDate: '02 Aug 2026',
      expiryDate: '02 Aug 2028',
      verdict: ScanVerdict.suspicious,
      timeLabel: '9:15 AM',
      mode: ScanMode.qrCode,
      reported: true,
      anomalyNote:
          'Duplicate QR serial scanned in 3 separate districts within 24 hours.',
      distributorName: 'Unverified Wholesale Lot',
    ),
    const ScanRecord(
      id: 'scn-103',
      productName: 'Crunchy Time Biscuits',
      brand: 'Unknown / Unlisted',
      code: '999000111222',
      batchCode: 'CT-041-U',
      mfgDate: '19 Nov 2026',
      expiryDate: '19 May 2027',
      verdict: ScanVerdict.notRegistered,
      timeLabel: 'yesterday',
      mode: ScanMode.barcode,
      anomalyNote:
          'Code does not match any registered GS1 or manufacturer batch.',
    ),
  ];

  @override
  Future<Result<List<ScanRecord>>> getRecentScans({bool forceRefresh = false}) {
    return _apiClient.getCachedOrFetch<List<ScanRecord>>(
      cacheKey: _recentCacheKey,
      forceRefresh: forceRefresh,
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 170));
        return List<ScanRecord>.unmodifiable(_scans);
      },
    );
  }

  @override
  Future<Result<ScanRecord>> verifyCode({
    required String code,
    required ScanMode mode,
  }) {
    final normalized = code.trim();
    return _apiClient.getCachedOrFetch<ScanRecord>(
      cacheKey: 'verify:${mode.name}:$normalized',
      ttl: const Duration(minutes: 2),
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 220));
        final record = _buildResultForCode(normalized, mode);
        _scans.insert(0, record);
        _apiClient.cache.set(
          _recentCacheKey,
          List<ScanRecord>.unmodifiable(_scans),
        );
        _profileRepository.incrementScans();
        return record;
      },
    );
  }

  @override
  Future<Result<ScanRecord>> reportSuspiciousScan({
    required String scanId,
    required String notes,
  }) {
    return _apiClient.mutate<ScanRecord>(
      invalidatePrefixes: const ['scans:'],
      action: () async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
        final index = _scans.indexWhere((s) => s.id == scanId);
        if (index == -1) {
          throw const ApiException(
            message: 'Scan record not found.',
            statusCode: 404,
          );
        }
        final updated = _scans[index].copyWith(reported: true);
        _scans[index] = updated;
        _apiClient.cache.set(
          _recentCacheKey,
          List<ScanRecord>.unmodifiable(_scans),
        );
        _profileRepository.incrementScans(reported: true);
        return updated;
      },
    );
  }

  ScanRecord _buildResultForCode(String code, ScanMode mode) {
    final lower = code.toLowerCase();
    final id = 'scn-${DateTime.now().millisecondsSinceEpoch}';

    if (lower.contains('fake') ||
        lower.contains('suspicious') ||
        code == '890123456002' ||
        lower.contains('komol')) {
      return ScanRecord(
        id: id,
        productName: 'Komol Beauty Cream 50g',
        brand: 'Komol Cosmetics',
        code: code.isEmpty ? '890123456002' : code,
        batchCode: 'KM-9921-X',
        mfgDate: '02 Aug 2026',
        expiryDate: '02 Aug 2028',
        verdict: ScanVerdict.suspicious,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote:
            'Warning: Batch seal checksum mismatch & duplicate QR telemetry.',
        distributorName: 'Unverified Wholesale Lot',
      );
    }

    if (lower.contains('unknown') ||
        lower.contains('unreg') ||
        code == '999000111222' ||
        lower.contains('biscuit')) {
      return ScanRecord(
        id: id,
        productName: 'Crunchy Time Biscuits',
        brand: 'Unlisted Producer',
        code: code.isEmpty ? '999000111222' : code,
        batchCode: 'CT-041-U',
        mfgDate: '19 Nov 2026',
        expiryDate: '19 May 2027',
        verdict: ScanVerdict.notRegistered,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote:
            'Not registered in TrueScan manufacturer directory. Verify invoice.',
      );
    }

    if (code.isEmpty ||
        code == '890123456001' ||
        code == '890123456003' ||
        lower.contains('shuddho') ||
        lower.contains('dudh') ||
        lower.contains('genuine') ||
        lower.contains('verified')) {
      return ScanRecord(
        id: id,
        productName: code == '890123456003'
            ? 'Dudh Bari UHT Milk 1L'
            : 'Shuddho Soybean Oil 5L',
        brand: code == '890123456003'
            ? 'Dudh Bari Dairy Co.'
            : 'Shuddho Agro Ltd.',
        code: code.isEmpty ? '890123456001' : code,
        batchCode: code == '890123456003' ? 'DB-2026-88A' : 'SH-2026-11B',
        mfgDate: '14 Oct 2026',
        expiryDate: code == '890123456003' ? '07 Dec 2026' : '14 Oct 2027',
        verdict: ScanVerdict.genuine,
        timeLabel: 'Just now',
        mode: mode,
        distributorName: 'Dhaka North Authorized Depot',
      );
    }

    return ScanRecord(
      id: id,
      productName: 'Scanned ${mode.label}',
      brand: 'External / Unregistered Code',
      code: code,
      batchCode: 'LIVE-SCAN',
      mfgDate: '—',
      expiryDate: '—',
      verdict: ScanVerdict.notRegistered,
      timeLabel: 'Just now',
      mode: mode,
      anomalyNote:
          'Decoded live ${mode.label}: "$code". Code is not in TrueScan manufacturer registry yet.',
    );
  }
}
