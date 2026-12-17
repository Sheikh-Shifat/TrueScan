import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../contracts/profile_service.dart';
import '../mock/mock_profile_service.dart';
import '../network/api_client.dart';

/// Cache-first [ProfileRepository] backed by Supabase `public.profiles`.
///
/// Falls back to [MockProfileRepository] when running in guest demo mode
/// or before the database schema is applied.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({
    required this._apiClient,
    required this._client,
    required this._fallback,
  });

  final ApiClient _apiClient;
  final SupabaseClient _client;
  final MockProfileRepository _fallback;

  static const String _profileCacheKey = 'supabase:profile:active';

  static const List<SellerBadge> _defaultBadges = [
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
      subtitle: 'Joined 2026',
      icon: Icons.auto_awesome_outlined,
      color: AppColors.primaryDark,
    ),
  ];

  @override
  Future<Result<UserProfile>> getProfile({bool forceRefresh = false}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.getProfile(forceRefresh: forceRefresh);
    }

    final result = await _apiClient.getCachedOrFetch<UserProfile>(
      cacheKey: '$_profileCacheKey:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () => fetchOrCreateProfileForUser(user),
    );

    if (result case ApiFailure<UserProfile>(staleData: null)) {
      return _fallback.getProfile(forceRefresh: forceRefresh);
    }
    return result;
  }

  /// Fetches the authoritative profile row for [user], falling back to auth
  /// metadata if the `profiles` table is not provisioned yet.
  Future<UserProfile> fetchOrCreateProfileForUser(User user) async {
    try {
      final row = await _client
          .from('profiles')
          .select(
            'id, email, full_name, phone, role, shop_name, location, '
            'scans_count, reports_count',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (row != null) {
        return mapRowToProfile(row);
      }
    } on PostgrestException {
      // Fall back to user metadata when schema/RLS is not yet applied.
    }

    final meta = user.userMetadata ?? const <String, dynamic>{};
    final requestedRole =
        (meta['role'] as String?) ??
        (meta['requested_role'] as String?) ??
        'customer';
    final role = UserRole.values.firstWhere(
      (r) => r.name == requestedRole,
      orElse: () => UserRole.customer,
    );
    final fullName =
        (meta['full_name'] as String?) ??
        (meta['user_name'] as String?) ??
        (user.email?.split('@').first ?? 'TrueScan User');

    return buildProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: fullName,
      phone:
          (meta['phone_number'] as String?) ?? (meta['phone'] as String?) ?? '',
      role: role,
      shopName:
          (meta['shop_name'] as String?) ??
          (role == UserRole.retailer
              ? 'My TrueScan Store'
              : 'Personal Shopper Account'),
      location:
          (meta['shop_area'] as String?) ??
          (meta['location'] as String?) ??
          'Dhaka',
      scansCount: 0,
      reportsCount: 0,
    );
  }

  UserProfile mapRowToProfile(Map<String, dynamic> row) {
    final roleStr = (row['role'] as String?) ?? 'customer';
    final role = UserRole.values.firstWhere(
      (r) => r.name == roleStr,
      orElse: () => UserRole.customer,
    );
    final fullName = (row['full_name'] as String?) ?? 'TrueScan User';
    final shopName = (row['shop_name'] as String?) ?? 'Personal Account';
    final location = (row['location'] as String?) ?? 'Dhaka';

    return buildProfile(
      id: (row['id'] as String?) ?? '',
      email: (row['email'] as String?) ?? '',
      fullName: fullName,
      phone: (row['phone'] as String?) ?? '',
      role: role,
      shopName: shopName,
      location: location,
      scansCount: (row['scans_count'] as int?) ?? 0,
      reportsCount: (row['reports_count'] as int?) ?? 0,
    );
  }

  UserProfile buildProfile({
    required String id,
    required String email,
    required String fullName,
    required String phone,
    required UserRole role,
    required String shopName,
    required String location,
    required int scansCount,
    required int reportsCount,
  }) {
    final trimmed = fullName.trim();
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : (trimmed.isNotEmpty
              ? trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase()
              : 'TS');
    final greeting = parts.isNotEmpty ? parts.first : 'User';

    final tierLabel = switch (role) {
      UserRole.retailer => 'Trusted Seller · Verified',
      UserRole.customer => 'Verified Shopper',
      UserRole.admin => 'Trust Moderator · Admin',
    };

    return UserProfile(
      id: id,
      initials: initials,
      greetingName: greeting,
      fullName: trimmed.isEmpty ? 'TrueScan User' : trimmed,
      shopName: shopName,
      locationLabel: location,
      tierLabel: tierLabel,
      role: role,
      scansCount: scansCount,
      reportsCount: reportsCount,
      lossAvoidedLabel: 'Tk ${scansCount * 50}',
      phone: phone,
      email: email,
      address: location,
      earnedBadgesCount: 3,
      totalBadgesCount: 8,
      badges: _defaultBadges,
    );
  }

  @override
  Future<Result<UserProfile>> updateRole(UserRole role) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return _fallback.updateRole(role);
    }
    _apiClient.cache.invalidatePrefix(_profileCacheKey);
    return getProfile(forceRefresh: true);
  }
}
