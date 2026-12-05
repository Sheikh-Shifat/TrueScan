import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../contracts/profile_service.dart';
import '../network/api_client.dart';

/// Cache-first mock repository for user profile & seller badges.
///
/// TODO(supabase): Replace with Supabase queries on `profiles` and `badges`.
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({required this._apiClient});

  final ApiClient _apiClient;
  static const String _profileCacheKey = 'profile:active';

  UserProfile _currentProfile = const UserProfile(
    id: 'usr-rahim-01',
    initials: 'RH',
    greetingName: 'Rahim',
    fullName: 'Rahim Hossain',
    shopName: 'Rahim General Store',
    locationLabel: 'Mirpur 10',
    tierLabel: 'Trusted Seller · Level 3',
    role: UserRole.retailer,
    scansCount: 312,
    reportsCount: 6,
    lossAvoidedLabel: 'Tk 18k',
    phone: '+880 1712-345678',
    email: 'rahim.store@gmail.com',
    address: 'House 12, Road 5, Mirpur 10, Dhaka',
    earnedBadgesCount: 3,
    totalBadgesCount: 8,
    badges: [
      SellerBadge(
        id: 'bdg-fake-buster',
        title: 'Fake Buster',
        subtitle: '2 fakes confirmed',
        icon: Icons.verified_user_outlined,
        color: AppColors.red,
      ),
      SellerBadge(
        id: 'bdg-expiry-hero',
        title: 'Expiry Hero',
        subtitle: '0 expired last month',
        icon: Icons.schedule_rounded,
        color: AppColors.amberDark,
      ),
      SellerBadge(
        id: 'bdg-early-adopter',
        title: 'Early Adopter',
        subtitle: 'Joined Nov 2026',
        icon: Icons.auto_awesome_outlined,
        color: AppColors.primaryDark,
      ),
    ],
  );

  @override
  Future<Result<UserProfile>> getProfile({bool forceRefresh = false}) {
    return _apiClient.getCachedOrFetch<UserProfile>(
      cacheKey: _profileCacheKey,
      forceRefresh: forceRefresh,
      fetcher: () async {
        await Future<void>.delayed(const Duration(milliseconds: 160));
        return _currentProfile;
      },
    );
  }

  @override
  Future<Result<UserProfile>> updateRole(UserRole role) {
    return _apiClient.mutate<UserProfile>(
      invalidatePrefixes: const ['profile:'],
      action: () async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        _currentProfile = _presetForRole(role);
        _apiClient.cache.set(_profileCacheKey, _currentProfile);
        return _currentProfile;
      },
    );
  }

  /// Applies signed-in session details to the cached active profile.
  Future<Result<UserProfile>> applySignIn({
    required UserRole role,
    required String identifier,
  }) {
    return _apiClient.mutate<UserProfile>(
      invalidatePrefixes: const ['profile:'],
      action: () async {
        await Future<void>.delayed(const Duration(milliseconds: 140));
        final preset = _presetForRole(role);
        _currentProfile = identifier.contains('@')
            ? preset.copyWith(email: identifier.trim())
            : preset;
        _apiClient.cache.set(_profileCacheKey, _currentProfile);
        return _currentProfile;
      },
    );
  }

  /// Applies newly registered user details to the cached active profile.
  Future<Result<UserProfile>> applySignUp({
    required UserRole role,
    required String fullName,
    required String email,
    required String phone,
    String? shopName,
    String? location,
    String? adminDepartmentId,
  }) {
    return _apiClient.mutate<UserProfile>(
      invalidatePrefixes: const ['profile:'],
      action: () async {
        await Future<void>.delayed(const Duration(milliseconds: 160));
        final trimmedName = fullName.trim();
        final preset = _presetForRole(role);
        final parts = trimmedName
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .toList();
        final initials = parts.length >= 2
            ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
            : (trimmedName.isNotEmpty
                  ? trimmedName.substring(0, trimmedName.length >= 2 ? 2 : 1).toUpperCase()
                  : preset.initials);
        final greeting = parts.isNotEmpty ? parts.first : preset.greetingName;

        _currentProfile = preset.copyWith(
          initials: initials,
          greetingName: greeting,
          fullName: trimmedName.isEmpty ? preset.fullName : trimmedName,
          email: email.trim().isEmpty ? preset.email : email.trim(),
          phone: phone.trim().isEmpty ? preset.phone : phone.trim(),
          shopName: switch (role) {
            UserRole.retailer =>
              (shopName != null && shopName.trim().isNotEmpty)
                  ? shopName.trim()
                  : preset.shopName,
            UserRole.customer => 'Personal Shopper Account',
            UserRole.admin =>
              (adminDepartmentId != null && adminDepartmentId.trim().isNotEmpty)
                  ? 'TrueScan Ops · ${adminDepartmentId.trim()}'
                  : preset.shopName,
          },
          locationLabel: (location != null && location.trim().isNotEmpty)
              ? location.trim()
              : preset.locationLabel,
          address: (location != null && location.trim().isNotEmpty)
              ? location.trim()
              : preset.address,
        );
        _apiClient.cache.set(_profileCacheKey, _currentProfile);
        return _currentProfile;
      },
    );
  }

  UserProfile _presetForRole(UserRole role) {
    return switch (role) {
      UserRole.retailer => UserProfile(
        id: 'usr-rahim-01',
        initials: 'RH',
        greetingName: 'Rahim',
        fullName: 'Rahim Hossain',
        shopName: 'Rahim General Store',
        locationLabel: 'Mirpur 10',
        tierLabel: 'Trusted Seller · Level 3',
        role: UserRole.retailer,
        scansCount: 312,
        reportsCount: 6,
        lossAvoidedLabel: 'Tk 18k',
        phone: '+880 1712-345678',
        email: 'rahim.store@gmail.com',
        address: 'House 12, Road 5, Mirpur 10, Dhaka',
        earnedBadgesCount: 3,
        totalBadgesCount: 8,
        badges: _currentProfile.badges,
      ),
      UserRole.customer => UserProfile(
        id: 'usr-amina-02',
        initials: 'AR',
        greetingName: 'Amina',
        fullName: 'Amina Rahman',
        shopName: 'Personal Shopper Account',
        locationLabel: 'Dhanmondi, Dhaka',
        tierLabel: 'Verified Shopper · Level 2',
        role: UserRole.customer,
        scansCount: 64,
        reportsCount: 2,
        lossAvoidedLabel: 'Tk 4.2k',
        phone: '+880 1819-654321',
        email: 'amina.rahman@gmail.com',
        address: 'Road 7A, Dhanmondi, Dhaka',
        earnedBadgesCount: 3,
        totalBadgesCount: 8,
        badges: _currentProfile.badges,
      ),
      UserRole.admin => UserProfile(
        id: 'usr-admin-03',
        initials: 'TM',
        greetingName: 'Tariq',
        fullName: 'Tariq Mahmud',
        shopName: 'TrueScan Compliance Ops',
        locationLabel: 'HQ Moderation Desk',
        tierLabel: 'Trust Moderator · Admin',
        role: UserRole.admin,
        scansCount: 890,
        reportsCount: 47,
        lossAvoidedLabel: 'Tk 3.4L',
        phone: '+880 1911-009988',
        email: 'tariq.admin@truescan.org',
        address: 'TrueScan Trust Hub, Gulshan 2, Dhaka',
        earnedBadgesCount: 3,
        totalBadgesCount: 8,
        badges: _currentProfile.badges,
      ),
    };
  }

  void incrementScans({bool reported = false}) {
    _currentProfile = _currentProfile.copyWith(
      scansCount: _currentProfile.scansCount + 1,
      reportsCount: reported
          ? _currentProfile.reportsCount + 1
          : _currentProfile.reportsCount,
    );
    _apiClient.cache.set(_profileCacheKey, _currentProfile);
  }
}
