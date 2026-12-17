import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:truescan/core/config/supabase_config.dart';
import 'package:truescan/models/user_profile.dart';
import 'package:truescan/services/cache/memory_cache.dart';
import 'package:truescan/services/mock/mock_profile_service.dart';
import 'package:truescan/services/network/api_client.dart';
import 'package:truescan/services/supabase/supabase_profile_repository.dart';

void main() {
  test('SupabaseConfig points to TrueScan Supabase project and is configured', () {
    expect(SupabaseConfig.url, 'https://ecfcblkddcphckygfgjo.supabase.co');
    expect(
      SupabaseConfig.publishableKey,
      'sb_publishable_5dpnTp8dU1TAeXzXXMQphg_mtzhfNAm',
    );
    expect(SupabaseConfig.isConfigured, isTrue);
  });

  test('SupabaseProfileRepository maps database profile rows accurately', () {
    final cache = MemoryCache();
    final apiClient = ApiClient(cache: cache);
    final mockClient = SupabaseClient(
      SupabaseConfig.url,
      SupabaseConfig.publishableKey,
    );
    final repo = SupabaseProfileRepository(
      apiClient: apiClient,
      client: mockClient,
      fallback: MockProfileRepository(apiClient: apiClient),
    );

    final profile = repo.mapRowToProfile({
      'id': 'usr-123',
      'email': 'rahim@example.com',
      'full_name': 'Rahim Hossain',
      'phone': '+880 1712-345678',
      'role': 'retailer',
      'shop_name': 'Rahim General Store',
      'location': 'Mirpur 10',
      'scans_count': 12,
      'reports_count': 1,
    });

    expect(profile.id, 'usr-123');
    expect(profile.initials, 'RH');
    expect(profile.role, UserRole.retailer);
    expect(profile.shopName, 'Rahim General Store');
    expect(profile.scansCount, 12);
  });

  test('SupabaseProfileRepository falls back cleanly to sign-up metadata', () async {
    final cache = MemoryCache();
    final apiClient = ApiClient(cache: cache);
    final mockClient = SupabaseClient(
      SupabaseConfig.url,
      SupabaseConfig.publishableKey,
    );
    final repo = SupabaseProfileRepository(
      apiClient: apiClient,
      client: mockClient,
      fallback: MockProfileRepository(apiClient: apiClient),
    );

    const user = User(
      id: 'usr-meta-1',
      appMetadata: {},
      userMetadata: {
        'full_name': 'Karim Uddin',
        'phone_number': '+880 1700-112233',
        'shop_name': 'Karim Mart',
        'shop_area': 'Uttara Sector 7',
        'role': 'retailer',
      },
      aud: 'authenticated',
      email: 'karim@example.com',
      createdAt: '2026-12-17T00:00:00Z',
    );

    final profile = await repo.fetchOrCreateProfileForUser(user);
    expect(profile.fullName, 'Karim Uddin');
    expect(profile.phone, '+880 1700-112233');
    expect(profile.shopName, 'Karim Mart');
    expect(profile.locationLabel, 'Uttara Sector 7');
    expect(profile.role, UserRole.retailer);
  });
}
