import 'dart:async' show StreamSubscription, unawaited;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthState, Supabase;
import '../models/product_item.dart';
import '../models/scan_record.dart';
import '../models/shop_summary.dart';
import '../models/user_profile.dart';
import '../services/cache/memory_cache.dart';
import '../services/contracts/ai_insight_service.dart';
import '../services/contracts/auth_service.dart';
import '../services/contracts/inventory_service.dart';
import '../services/contracts/profile_service.dart';
import '../services/contracts/verification_service.dart';
import '../services/mock/mock_ai_insight_service.dart';
import '../services/mock/mock_auth_service.dart';
import '../services/mock/mock_inventory_service.dart';
import '../services/mock/mock_profile_service.dart';
import '../services/mock/mock_verification_service.dart';
import '../services/network/api_client.dart';
import '../services/supabase/supabase_auth_service.dart';
import '../services/supabase/supabase_inventory_repository.dart';
import '../services/supabase/supabase_profile_repository.dart';
import '../services/supabase/supabase_verification_repository.dart';

/// Central state controller for TrueScan.
///
/// Uses [ChangeNotifier] for fast rebuilds and preserves state across Hot Reload.
class AppController extends ChangeNotifier {
  AppController({
    required this._authService,
    required this._verificationRepository,
    required this._inventoryRepository,
    required this._profileRepository,
    required this._aiInsightService,
  }) {
    if (_authService is SupabaseAuthService) {
      _authSub = _authService.onAuthStateChange.listen(_handleAuthStateChange);
    }
  }

  /// Convenience factory wiring all cache-first mock repositories.
  factory AppController.createMock() {
    final cache = MemoryCache();
    final apiClient = ApiClient(cache: cache);
    final profileRepo = MockProfileRepository(apiClient: apiClient);
    final authService = MockAuthService(profileRepository: profileRepo);
    final verificationRepo = MockVerificationRepository(
      apiClient: apiClient,
      profileRepository: profileRepo,
    );
    final inventoryRepo = MockInventoryRepository(apiClient: apiClient);
    const aiService = MockAiInsightService();

    return AppController(
      authService: authService,
      verificationRepository: verificationRepo,
      inventoryRepository: inventoryRepo,
      profileRepository: profileRepo,
      aiInsightService: aiService,
    );
  }

  /// Factory wiring live Supabase auth & repositories with mock fallback.
  factory AppController.createSupabase() {
    final client = Supabase.instance.client;
    final cache = MemoryCache();
    final apiClient = ApiClient(cache: cache);

    final mockProfile = MockProfileRepository(apiClient: apiClient);
    final mockVerification = MockVerificationRepository(
      apiClient: apiClient,
      profileRepository: mockProfile,
    );
    final mockInventory = MockInventoryRepository(apiClient: apiClient);

    final profileRepo = SupabaseProfileRepository(
      apiClient: apiClient,
      client: client,
      fallback: mockProfile,
    );
    final authService = SupabaseAuthService(
      client: client,
      profileRepository: profileRepo,
      apiClient: apiClient,
    );
    final verificationRepo = SupabaseVerificationRepository(
      apiClient: apiClient,
      client: client,
      fallback: mockVerification,
    );
    final inventoryRepo = SupabaseInventoryRepository(
      apiClient: apiClient,
      client: client,
      fallback: mockInventory,
    );

    final controller = AppController(
      authService: authService,
      verificationRepository: verificationRepo,
      inventoryRepository: inventoryRepo,
      profileRepository: profileRepo,
      aiInsightService: const MockAiInsightService(),
    );
    if (authService.currentSession != null) {
      controller.restoreInitialSession();
    }
    return controller;
  }

  final AuthService _authService;
  final VerificationRepository _verificationRepository;
  final InventoryRepository _inventoryRepository;
  final ProfileRepository _profileRepository;
  final AiInsightService _aiInsightService;
  StreamSubscription<AuthState>? _authSub;

  // Navigation & role state
  UserRole _selectedRole = UserRole.retailer;
  int _activeTabIndex = 0;
  final Set<int> _activatedTabs = <int>{};
  bool _hasPrefetched = false;

  // Progressive async states
  AsyncState<ShopSummary> _summaryState = const AsyncInitial<ShopSummary>();
  AsyncState<List<AttentionAlert>> _alertsState =
      const AsyncInitial<List<AttentionAlert>>();
  AsyncState<List<ScanRecord>> _recentScansState =
      const AsyncInitial<List<ScanRecord>>();
  AsyncState<List<ProductItem>> _inventoryState =
      const AsyncInitial<List<ProductItem>>();
  AsyncState<UserProfile> _profileState = const AsyncInitial<UserProfile>();

  // Scan screen state
  ScanMode _scanMode = ScanMode.barcode;
  bool _isScanning = false;
  bool _isAuthBusy = false;
  String? _authError;
  ScanRecord? _lastScanResult;
  String? _lastAiNote;

  UserRole get selectedRole => _selectedRole;
  int get activeTabIndex => _activeTabIndex;
  Set<int> get activatedTabs => Set<int>.unmodifiable(_activatedTabs);

  AsyncState<ShopSummary> get summaryState => _summaryState;
  AsyncState<List<AttentionAlert>> get alertsState => _alertsState;
  AsyncState<List<ScanRecord>> get recentScansState => _recentScansState;
  AsyncState<List<ProductItem>> get inventoryState => _inventoryState;
  AsyncState<UserProfile> get profileState => _profileState;

  ScanMode get scanMode => _scanMode;
  bool get isScanning => _isScanning;
  bool get isAuthBusy => _isAuthBusy;
  String? get authError => _authError;
  ScanRecord? get lastScanResult => _lastScanResult;
  String? get lastAiNote => _lastAiNote;

  VoidCallback? onOAuthSignedIn;

  bool get supportsGitHubAuth => _authService is SupabaseAuthService;

  bool get hasActiveSession =>
      _authService is SupabaseAuthService &&
      _authService.currentSession != null;

  /// Restores persisted session state before `runApp` without triggering
  /// synchronous widget rebuilds during initial build.
  void restoreInitialSession() {
    _activeTabIndex = 0;
    _activatedTabs.add(0);
    unawaited(_loadHomeData(forceRefresh: true));
  }

  void _handleAuthStateChange(AuthState state) {
    if (state.event == AuthChangeEvent.signedIn) {
      if (!_isAuthBusy) {
        prepareShellEntry(initialTab: 0);
        unawaited(_loadHomeData(forceRefresh: true));
        onOAuthSignedIn?.call();
      }
    } else if (state.event == AuthChangeEvent.tokenRefreshed) {
      unawaited(_loadHomeData(forceRefresh: true));
    } else if (state.event == AuthChangeEvent.signedOut) {
      _authError = null;
      notifyListeners();
    }
  }

  /// Starts GitHub OAuth flow via Supabase when configured.
  Future<bool> signInWithGitHub() async {
    if (_authService is! SupabaseAuthService) return false;
    _isAuthBusy = true;
    _authError = null;
    notifyListeners();

    final res = await _authService.signInWithGitHub();
    _isAuthBusy = false;
    if (res case ApiFailure<void>(error: final e)) {
      _authError = e.message;
      notifyListeners();
      return false;
    }
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  /// Updates the active role on Welcome or Profile and syncs profile state.
  Future<void> selectRole(UserRole role) async {
    _selectedRole = role;
    _authError = null;
    notifyListeners();
    final result = await _authService.switchActiveRole(role);
    if (result case ApiSuccess<UserProfile>(data: final profile)) {
      _profileState = AsyncData<UserProfile>(profile);
      notifyListeners();
    }
  }

  /// Signs in with mock credentials for Customer, Retailer, or Admin.
  Future<bool> signIn({
    required UserRole role,
    required String identifier,
    required String password,
    String? adminAccessCode,
  }) async {
    _isAuthBusy = true;
    _authError = null;
    _selectedRole = role;
    notifyListeners();

    final res = await _authService.signInWithRole(
      identifier: identifier,
      password: password,
      role: role,
      adminAccessCode: adminAccessCode,
    );

    _isAuthBusy = false;
    switch (res) {
      case ApiSuccess<UserProfile>(data: final profile):
        _profileState = AsyncData<UserProfile>(profile);
        prepareShellEntry(initialTab: 0);
        return true;
      case ApiFailure<UserProfile>(error: final e):
        _authError = e.message;
        notifyListeners();
        return false;
    }
  }

  /// Registers a mock account for Customer, Shop Owner / Retailer, or Admin.
  Future<bool> signUp({
    required UserRole role,
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? shopName,
    String? location,
    String? adminDepartmentId,
    String? adminInviteCode,
  }) async {
    _isAuthBusy = true;
    _authError = null;
    _selectedRole = role;
    notifyListeners();

    final res = await _authService.signUpWithRole(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      role: role,
      shopName: shopName,
      location: location,
      adminDepartmentId: adminDepartmentId,
      adminInviteCode: adminInviteCode,
    );

    _isAuthBusy = false;
    switch (res) {
      case ApiSuccess<UserProfile>(data: final profile):
        _profileState = AsyncData<UserProfile>(profile);
        prepareShellEntry(initialTab: 0);
        return true;
      case ApiFailure<UserProfile>(error: final e):
        _authError = e.message;
        notifyListeners();
        return false;
    }
  }

  /// Marks the selected tab active and triggers lazy loading if needed.
  void setTab(int index) {
    _activeTabIndex = index;
    _activatedTabs.add(index);
    notifyListeners();
    ensureTabLoaded(index);
  }

  /// Prepares initial entry tab when navigating from WelcomeScreen.
  void prepareShellEntry({int initialTab = 0}) {
    _activeTabIndex = initialTab;
    _activatedTabs.add(initialTab);
    notifyListeners();
    ensureTabLoaded(initialTab);
  }

  /// Pre-warms dashboard & profile caches in the background after Welcome frame.
  void prefetchDashboard() {
    if (_hasPrefetched) return;
    _hasPrefetched = true;
    unawaited(_loadHomeData());
    unawaited(_loadProfileData());
  }

  /// Lazily loads data for [tabIndex] on first visit, showing skeleton first.
  Future<void> ensureTabLoaded(int tabIndex, {bool forceRefresh = false}) async {
    switch (tabIndex) {
      case 0:
        await _loadHomeData(forceRefresh: forceRefresh);
      case 1:
        await _loadRecentScans(forceRefresh: forceRefresh);
      case 2:
        await Future.wait([
          _loadSummary(forceRefresh: forceRefresh),
          _loadInventory(forceRefresh: forceRefresh),
        ]);
      case 3:
        await _loadProfileData(forceRefresh: forceRefresh);
    }
  }

  Future<void> _loadHomeData({bool forceRefresh = false}) async {
    await Future.wait([
      _loadSummary(forceRefresh: forceRefresh),
      _loadAlerts(forceRefresh: forceRefresh),
      _loadRecentScans(forceRefresh: forceRefresh),
      _loadProfileData(forceRefresh: forceRefresh),
    ]);
  }

  Future<void> _loadSummary({bool forceRefresh = false}) async {
    if (_summaryState is AsyncInitial<ShopSummary> || forceRefresh) {
      _summaryState = AsyncLoading<ShopSummary>(
        previousData: _summaryState.valueOrNull,
      );
      notifyListeners();
    }
    final res = await _inventoryRepository.getShopSummary(
      forceRefresh: forceRefresh,
    );
    _summaryState = switch (res) {
      ApiSuccess<ShopSummary>(data: final d, fromCache: final c) =>
        AsyncData<ShopSummary>(d, fromCache: c),
      ApiFailure<ShopSummary>(error: final e, staleData: final s) =>
        AsyncError<ShopSummary>(e.message, fallbackData: s),
    };
    notifyListeners();
  }

  Future<void> _loadAlerts({bool forceRefresh = false}) async {
    if (_alertsState is AsyncInitial<List<AttentionAlert>> || forceRefresh) {
      _alertsState = AsyncLoading<List<AttentionAlert>>(
        previousData: _alertsState.valueOrNull,
      );
      notifyListeners();
    }
    final res = await _inventoryRepository.getAttentionAlerts(
      forceRefresh: forceRefresh,
    );
    _alertsState = switch (res) {
      ApiSuccess<List<AttentionAlert>>(data: final d, fromCache: final c) =>
        AsyncData<List<AttentionAlert>>(d, fromCache: c),
      ApiFailure<List<AttentionAlert>>(error: final e, staleData: final s) =>
        AsyncError<List<AttentionAlert>>(e.message, fallbackData: s),
    };
    notifyListeners();
  }

  Future<void> _loadRecentScans({bool forceRefresh = false}) async {
    if (_recentScansState is AsyncInitial<List<ScanRecord>> || forceRefresh) {
      _recentScansState = AsyncLoading<List<ScanRecord>>(
        previousData: _recentScansState.valueOrNull,
      );
      notifyListeners();
    }
    final res = await _verificationRepository.getRecentScans(
      forceRefresh: forceRefresh,
    );
    _recentScansState = switch (res) {
      ApiSuccess<List<ScanRecord>>(data: final d, fromCache: final c) =>
        AsyncData<List<ScanRecord>>(d, fromCache: c),
      ApiFailure<List<ScanRecord>>(error: final e, staleData: final s) =>
        AsyncError<List<ScanRecord>>(e.message, fallbackData: s),
    };
    notifyListeners();
  }

  Future<void> _loadInventory({bool forceRefresh = false}) async {
    if (_inventoryState is AsyncInitial<List<ProductItem>> || forceRefresh) {
      _inventoryState = AsyncLoading<List<ProductItem>>(
        previousData: _inventoryState.valueOrNull,
      );
      notifyListeners();
    }
    final res = await _inventoryRepository.getInventoryItems(
      forceRefresh: forceRefresh,
    );
    _inventoryState = switch (res) {
      ApiSuccess<List<ProductItem>>(data: final d, fromCache: final c) =>
        AsyncData<List<ProductItem>>(d, fromCache: c),
      ApiFailure<List<ProductItem>>(error: final e, staleData: final s) =>
        AsyncError<List<ProductItem>>(e.message, fallbackData: s),
    };
    notifyListeners();
  }

  Future<void> _loadProfileData({bool forceRefresh = false}) async {
    if (_profileState is AsyncInitial<UserProfile> || forceRefresh) {
      _profileState = AsyncLoading<UserProfile>(
        previousData: _profileState.valueOrNull,
      );
      notifyListeners();
    }
    final res = await _profileRepository.getProfile(forceRefresh: forceRefresh);
    _profileState = switch (res) {
      ApiSuccess<UserProfile>(data: final d, fromCache: final c) =>
        AsyncData<UserProfile>(d.copyWith(role: _selectedRole), fromCache: c),
      ApiFailure<UserProfile>(error: final e, staleData: final s) =>
        AsyncError<UserProfile>(e.message, fallbackData: s),
    };
    notifyListeners();
  }

  void setScanMode(ScanMode mode) {
    _scanMode = mode;
    notifyListeners();
  }

  /// Runs a mock product verification using the cache-first repository.
  Future<ScanRecord?> verifyProductCode(String code, {ScanMode? mode}) async {
    final activeMode = mode ?? _scanMode;
    _isScanning = true;
    notifyListeners();

    final res = await _verificationRepository.verifyCode(
      code: code,
      mode: activeMode,
    );

    _isScanning = false;
    if (res case ApiSuccess<ScanRecord>(data: final record)) {
      _lastScanResult = record;
      _lastAiNote = await _aiInsightService.analyzeScanAnomaly(record);
      await _loadRecentScans(forceRefresh: true);
      await _loadProfileData(forceRefresh: true);
      notifyListeners();
      return record;
    }

    notifyListeners();
    return null;
  }

  Future<bool> reportScan(String scanId, {String notes = 'Reported by shop'}) async {
    final res = await _verificationRepository.reportSuspiciousScan(
      scanId: scanId,
      notes: notes,
    );
    if (res case ApiSuccess<ScanRecord>(data: final updated)) {
      if (_lastScanResult?.id == updated.id) {
        _lastScanResult = updated;
      }
      await _loadRecentScans(forceRefresh: true);
      await _loadProfileData(forceRefresh: true);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> addInventoryProduct({
    required String name,
    required String brand,
    required String category,
    required String barcode,
    required int quantity,
    required String expiryDateLabel,
  }) async {
    final res = await _inventoryRepository.addProduct(
      name: name,
      brand: brand,
      category: category,
      barcode: barcode,
      quantity: quantity,
      expiryDateLabel: expiryDateLabel,
    );
    if (res.isSuccess) {
      await Future.wait([
        _loadInventory(forceRefresh: true),
        _loadSummary(forceRefresh: true),
      ]);
      return true;
    }
    return false;
  }

  Future<List<StockHistoryEntry>> fetchStockHistory() async {
    final res = await _inventoryRepository.getStockHistory();
    return res.dataOrNull ?? const [];
  }

  Future<String> exportInventoryCsv() async {
    final res = await _inventoryRepository.exportInventoryCsv();
    return res.dataOrNull ?? '';
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _activeTabIndex = 0;
    notifyListeners();
  }
}
