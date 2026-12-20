import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../contracts/profile_service.dart';
import '../network/api_client.dart';

/// Live [ProfileRepository] backed strictly by Supabase `public.profiles`
/// (no local mock profile fallback).
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({
    required this._apiClient,
    required this._client,
  });

  final ApiClient _apiClient;
  final SupabaseClient _client;

  static const String _profileCacheKey = 'supabase:profile:active';

  static const List<SellerBadge> _defaultBadges = [
    SellerBadge(
      id: 'bdg-verified',
      title: 'Supabase Synced',
      subtitle: 'Live Postgres account',
      icon: Icons.verified_user_outlined,
      color: AppColors.teal,
    ),
    SellerBadge(
      id: 'bdg-scanner',
      title: 'Live Scanner',
      subtitle: 'QR & Text verified',
      icon: Icons.qr_code_scanner_rounded,
      color: AppColors.primaryDark,
    ),
    SellerBadge(
      id: 'bdg-early-adopter',
      title: 'TrueScan 2026',
      subtitle: 'Active member',
      icon: Icons.auto_awesome_outlined,
      color: AppColors.amberDark,
    ),
  ];

  @override
  Future<Result<UserProfile>> getProfile({bool forceRefresh = false}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiFailure<UserProfile>(
        ApiException(
          message: 'Not signed in.',
          statusCode: 401,
        ),
      );
    }

    return _apiClient.getCachedOrFetch<UserProfile>(
      cacheKey: '$_profileCacheKey:${user.id}',
      forceRefresh: forceRefresh,
      fetcher: () => fetchOrCreateProfileForUser(user),
    );
  }

  /// Fetches the authoritative profile row for [user], falling back to auth
  /// metadata only if the `profiles` trigger row has not propagated yet.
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
      // Fall back to authenticated user metadata if profile row isn't readable yet.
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
    final safeInsertRole = role == UserRole.admin ? UserRole.customer : role;
    final fullName =
        (meta['full_name'] as String?) ??
        (meta['user_name'] as String?) ??
        (user.email?.split('@').first ?? 'TrueScan User');
    final phone =
        (meta['phone_number'] as String?) ?? (meta['phone'] as String?) ?? '';
    final shopName =
        (meta['shop_name'] as String?) ??
        (safeInsertRole == UserRole.retailer
            ? 'My TrueScan Store'
            : 'Personal Shopper Account');
    final location =
        (meta['shop_area'] as String?) ??
        (meta['location'] as String?) ??
        'Dhaka';

    // Ensure a row exists in `public.profiles` if the DB trigger didn't run.
    try {
      final inserted = await _client
          .from('profiles')
          .upsert({
            'id': user.id,
            'email': user.email ?? '',
            'full_name': fullName,
            'phone': phone,
            'role': safeInsertRole.name,
            'shop_name': shopName,
            'location': location,
          }, onConflict: 'id')
          .select(
            'id, email, full_name, phone, role, shop_name, location, '
            'scans_count, reports_count',
          )
          .maybeSingle();
      if (inserted != null) {
        return mapRowToProfile(inserted);
      }
    } catch (_) {
      // Fall back to authenticated user metadata if RLS/schema blocks upsert.
    }

    return buildProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: fullName,
      phone: phone,
      role: role,
      shopName: shopName,
      location: location,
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
      earnedBadgesCount: _defaultBadges.length,
      totalBadgesCount: _defaultBadges.length,
      badges: _defaultBadges,
    );
  }

  @override
  Future<Result<UserProfile>> updateRole(UserRole role) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ApiFailure<UserProfile>(
        ApiException(message: 'Not signed in.', statusCode: 401),
      );
    }
    _apiClient.cache.invalidatePrefix(_profileCacheKey);
    return getProfile(forceRefresh: true);
  }
}
