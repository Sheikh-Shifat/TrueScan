import 'package:truescan/controllers/app_controller.dart';
import 'package:truescan/models/product_item.dart';
import 'package:truescan/models/scan_record.dart';
import 'package:truescan/models/shop_summary.dart';
import 'package:truescan/models/user_profile.dart';
import 'package:truescan/services/contracts/auth_service.dart';
import 'package:truescan/services/contracts/inventory_service.dart';
import 'package:truescan/services/contracts/profile_service.dart';
import 'package:truescan/services/contracts/verification_service.dart';
import 'package:truescan/services/network/api_client.dart';
import 'package:truescan/services/supabase/supabase_inventory_repository.dart';
import 'package:truescan/services/verification/product_anomaly_analyzer.dart';

/// Test-only in-memory repositories simulating the 5-product Supabase Postgres
/// registry (`TS-REAL-1001..1003` and `TS-FAKE-2001..2002`) without network I/O.
AppController createTestController({
  bool requireEmailConfirmation = false,
  VerificationRepository? verificationRepository,
}) {
  final profileRepo = InMemoryProfileRepository();
  final authService = InMemoryAuthService(
    profileRepo,
    requireEmailConfirmation: requireEmailConfirmation,
  );
  final inventoryRepo = InMemoryInventoryRepository();

  return AppController(
    authService: authService,
    verificationRepository:
        verificationRepository ?? InMemoryVerificationRepository(),
    inventoryRepository: inventoryRepo,
    profileRepository: profileRepo,
    aiInsightService: const ProductAnomalyAnalyzer(),
  );
}

class InMemoryProfileRepository implements ProfileRepository {
  UserProfile? activeProfile;

  @override
  Future<Result<UserProfile>> getProfile({bool forceRefresh = false}) async {
    if (activeProfile == null) {
      return const ApiFailure<UserProfile>(
        ApiException(message: 'Not signed in', statusCode: 401),
      );
    }
    return ApiSuccess<UserProfile>(activeProfile!);
  }

  @override
  Future<Result<UserProfile>> updateRole(UserRole role) async {
    if (activeProfile != null) {
      activeProfile = activeProfile!.copyWith(role: role);
      return ApiSuccess<UserProfile>(activeProfile!);
    }
    return const ApiFailure<UserProfile>(
      ApiException(message: 'Not signed in', statusCode: 401),
    );
  }
}

class InMemoryAuthService implements AuthService {
  InMemoryAuthService(
    this._profileRepo, {
    this.requireEmailConfirmation = false,
  });

  final InMemoryProfileRepository _profileRepo;
  final bool requireEmailConfirmation;

  @override
  Future<Result<UserProfile>> signUpWithRole({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? shopName,
    String? location,
    String? adminDepartmentId,
    String? adminInviteCode,
  }) async {
    if (requireEmailConfirmation) {
      return ApiFailure<UserProfile>(
        ApiException(
          message:
              'Account created for ${email.trim()}! Check your email inbox to confirm your account, then sign in.',
          statusCode: 202,
        ),
      );
    }
    final first = fullName.trim().split(RegExp(r'\s+')).first;
    final profile = UserProfile(
      id: 'test-${role.name}-1',
      initials: first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase(),
      greetingName: first,
      fullName: fullName.trim(),
      shopName: (shopName != null && shopName.trim().isNotEmpty)
          ? shopName.trim()
          : (role == UserRole.retailer
                ? 'My TrueScan Store'
                : 'Personal Shopper Account'),
      locationLabel: (location != null && location.trim().isNotEmpty)
          ? location.trim()
          : 'Dhaka',
      tierLabel: '${role.shortLabel} · Verified',
      role: role,
      scansCount: 0,
      reportsCount: 0,
      lossAvoidedLabel: 'Tk 0',
      phone: phone.trim(),
      email: email.trim(),
      address: location?.trim() ?? 'Dhaka',
      earnedBadgesCount: 0,
      totalBadgesCount: 3,
      badges: const [],
    );
    _profileRepo.activeProfile = profile;
    return ApiSuccess<UserProfile>(profile);
  }

  @override
  Future<Result<UserProfile>> signInWithRole({
    required String identifier,
    required String password,
    required UserRole role,
    String? adminAccessCode,
  }) async {
    if (role == UserRole.admin &&
        (adminAccessCode == null || adminAccessCode.trim().length < 4)) {
      return const ApiFailure<UserProfile>(
        ApiException(message: 'Enter admin access code (min 4 characters)'),
      );
    }
    final name = role == UserRole.admin
        ? 'Tariq Mahmud'
        : role == UserRole.retailer
        ? 'Rahim Hossain'
        : 'Amina Rahman';
    final profile = UserProfile(
      id: 'test-${role.name}-signin',
      initials: 'TS',
      greetingName: name.split(' ').first,
      fullName: name,
      shopName: role == UserRole.admin
          ? 'TrueScan Compliance Ops'
          : role == UserRole.retailer
          ? 'Rahim General Store'
          : 'Personal Shopper Account',
      locationLabel: 'Dhaka',
      tierLabel: '${role.shortLabel} · Verified',
      role: role,
      scansCount: 0,
      reportsCount: 0,
      lossAvoidedLabel: 'Tk 0',
      phone: '+880 1700-000000',
      email: identifier.trim(),
      address: 'Dhaka',
      earnedBadgesCount: 0,
      totalBadgesCount: 3,
      badges: const [],
    );
    _profileRepo.activeProfile = profile;
    return ApiSuccess<UserProfile>(profile);
  }

  @override
  Future<Result<UserProfile>> switchActiveRole(UserRole role) {
    return _profileRepo.updateRole(role);
  }

  @override
  Future<Result<void>> signOut() async {
    _profileRepo.activeProfile = null;
    return const ApiSuccess<void>(null);
  }
}

class InMemoryVerificationRepository implements VerificationRepository {
  static const Map<String, Map<String, dynamic>> _seedProducts = {
    'TS-REAL-1001': {
      'product_code': 'TS-REAL-1001',
      'product_name': 'Shuddho Soybean Oil 5L',
      'brand': 'Shuddho Agro Ltd.',
      'batch_code': 'SH-2026-01',
      'mfg_date': '10 Jan 2026',
      'expiry_date': '10 Jan 2027',
      'distributor_name': 'Dhaka North Authorized Depot',
      'is_authentic': true,
      'status': 'real',
      'verification_note':
          'Authentic manufacturer batch verified in TrueScan Postgres registry.',
    },
    'TS-REAL-1002': {
      'product_code': 'TS-REAL-1002',
      'product_name': 'Dudh Bari UHT Milk 1L',
      'brand': 'Dudh Bari Dairy Co.',
      'batch_code': 'DB-2026-02',
      'mfg_date': '05 Feb 2026',
      'expiry_date': '05 Aug 2026',
      'distributor_name': 'Chattogram Cold Chain Hub',
      'is_authentic': true,
      'status': 'real',
      'verification_note': 'Authentic dairy lot verified with active seal.',
    },
    'TS-REAL-1003': {
      'product_code': 'TS-REAL-1003',
      'product_name': 'FreshLeaf Premium Tea 500g',
      'brand': 'Sylhet Tea Estates Ltd.',
      'batch_code': 'FL-2026-03',
      'mfg_date': '15 Mar 2026',
      'expiry_date': '15 Mar 2028',
      'distributor_name': 'Sylhet Authorized Distributor',
      'is_authentic': true,
      'status': 'real',
      'verification_note': 'Authentic estate-packed tea batch confirmed.',
    },
    'TS-FAKE-2001': {
      'product_code': 'TS-FAKE-2001',
      'product_name': 'Komol Beauty Cream 50g',
      'brand': 'Komol Cosmetics (Flagged Counterfeit)',
      'batch_code': 'KM-9921-FAKE',
      'mfg_date': '02 Aug 2026',
      'expiry_date': '02 Aug 2028',
      'distributor_name': 'Unverified Wholesale Lot',
      'is_authentic': false,
      'status': 'fake',
      'verification_note':
          'Counterfeit batch detected: duplicate QR serial reported across multiple districts.',
    },
    'TS-FAKE-2002': {
      'product_code': 'TS-FAKE-2002',
      'product_name': 'PureDrop Honey 250g',
      'brand': 'Unverified Bottler',
      'batch_code': 'PD-0044-FAKE',
      'mfg_date': '12 Sep 2026',
      'expiry_date': '12 Sep 2027',
      'distributor_name': 'Unregistered Supply Chain',
      'is_authentic': false,
      'status': 'fake',
      'verification_note':
          'Counterfeit alert: packaging seal failed authenticity checksum.',
    },
  };

  final List<ScanRecord> _history = [];

  @override
  Future<Result<List<ScanRecord>>> getRecentScans({
    bool forceRefresh = false,
  }) async {
    return ApiSuccess<List<ScanRecord>>(List<ScanRecord>.unmodifiable(_history));
  }

  @override
  Future<Result<ScanRecord>> verifyCode({
    required String code,
    required ScanMode mode,
    bool saveHistory = true,
  }) async {
    final key = code.trim().toUpperCase();
    final row = _seedProducts[key];
    final ScanRecord record;

    if (row != null && row['is_authentic'] == true && row['status'] == 'real') {
      record = ScanRecord(
        id: 'scn-${_history.length + 1}',
        productName: row['product_name'] as String,
        brand: row['brand'] as String,
        code: row['product_code'] as String,
        batchCode: row['batch_code'] as String,
        mfgDate: row['mfg_date'] as String,
        expiryDate: row['expiry_date'] as String,
        verdict: ScanVerdict.genuine,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote: row['verification_note'] as String?,
        distributorName: row['distributor_name'] as String?,
      );
    } else if (row != null &&
        (row['is_authentic'] == false || row['status'] == 'fake')) {
      record = ScanRecord(
        id: 'scn-${_history.length + 1}',
        productName: row['product_name'] as String,
        brand: row['brand'] as String,
        code: row['product_code'] as String,
        batchCode: row['batch_code'] as String,
        mfgDate: row['mfg_date'] as String,
        expiryDate: row['expiry_date'] as String,
        verdict: ScanVerdict.suspicious,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote: row['verification_note'] as String?,
        distributorName: row['distributor_name'] as String?,
      );
    } else {
      record = ScanRecord(
        id: 'scn-${_history.length + 1}',
        productName: 'Unregistered ${mode.label}',
        brand: 'Not in TrueScan Database',
        code: code.trim(),
        batchCode: 'NOT-FOUND',
        mfgDate: '—',
        expiryDate: '—',
        verdict: ScanVerdict.notRegistered,
        timeLabel: 'Just now',
        mode: mode,
        anomalyNote: 'Code "${code.trim()}" was not found in Supabase Postgres.',
      );
    }

    if (saveHistory) _history.insert(0, record);
    return ApiSuccess<ScanRecord>(record);
  }

  @override
  Future<Result<ScanRecord>> reportSuspiciousScan({
    required String scanId,
    required String notes,
  }) async {
    final idx = _history.indexWhere((s) => s.id == scanId);
    if (idx == -1) {
      return const ApiFailure<ScanRecord>(
        ApiException(message: 'Scan not found', statusCode: 404),
      );
    }
    final updated = _history[idx].copyWith(reported: true);
    _history[idx] = updated;
    return ApiSuccess<ScanRecord>(updated);
  }
}

class InMemoryInventoryRepository implements InventoryRepository {
  final List<ProductItem> _items = [];

  @override
  Future<Result<List<ProductItem>>> getInventoryItems({
    bool forceRefresh = false,
  }) async {
    return ApiSuccess<List<ProductItem>>(List<ProductItem>.unmodifiable(_items));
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
    final days = ProductItem.calculateDaysUntilExpiry(expiryDateLabel);
    final item = ProductItem(
      id: 'inv-${_items.length + 1}',
      name: name,
      brand: brand,
      category: category,
      barcode: barcode,
      batchCode: 'TS-TEST',
      quantity: quantity,
      reorderLevel: 10,
      mfgDateLabel: 'Today',
      expiryDateLabel: expiryDateLabel,
      daysUntilExpiry: days,
      stockStatus: ProductItem.calculateStockStatus(days, quantity, 10),
    );
    _items.insert(0, item);
    return ApiSuccess<ProductItem>(item);
  }

  @override
  Future<Result<ShopSummary>> getShopSummary({
    bool forceRefresh = false,
  }) async {
    return const ApiSuccess<ShopSummary>(
      SupabaseInventoryRepository.emptySummary,
    );
  }

  @override
  Future<Result<List<AttentionAlert>>> getAttentionAlerts({
    bool forceRefresh = false,
  }) async {
    return const ApiSuccess<List<AttentionAlert>>(<AttentionAlert>[]);
  }

  @override
  Future<Result<List<StockHistoryEntry>>> getStockHistory({
    bool forceRefresh = false,
  }) async {
    return const ApiSuccess<List<StockHistoryEntry>>(<StockHistoryEntry>[]);
  }

  @override
  Future<Result<String>> exportInventoryCsv() async {
    return const ApiSuccess<String>(
      'Name,Brand,Barcode,Batch,Quantity,Expiry,Status\n',
    );
  }
}
