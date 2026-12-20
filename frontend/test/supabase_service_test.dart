import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:truescan/core/config/supabase_config.dart';
import 'package:truescan/models/scan_record.dart';
import 'package:truescan/models/user_profile.dart';
import 'package:truescan/services/cache/memory_cache.dart';
import 'package:truescan/services/network/api_client.dart';
import 'package:truescan/services/supabase/supabase_profile_repository.dart';
import 'package:truescan/services/supabase/supabase_verification_repository.dart';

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
    final client = SupabaseClient(
      SupabaseConfig.url,
      SupabaseConfig.publishableKey,
    );
    final repo = SupabaseProfileRepository(
      apiClient: apiClient,
      client: client,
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

  test('SupabaseVerificationRepository evaluates 5 real/fake Postgres records with if/else-if/else logic', () {
    final cache = MemoryCache();
    final apiClient = ApiClient(cache: cache);
    final client = SupabaseClient(
      SupabaseConfig.url,
      SupabaseConfig.publishableKey,
    );
    final repo = SupabaseVerificationRepository(
      apiClient: apiClient,
      client: client,
    );

    final seedRows = <Map<String, dynamic>>[
      {
        'product_code': 'TS-REAL-1001',
        'product_name': 'Shuddho Soybean Oil 5L',
        'brand': 'Shuddho Agro Ltd.',
        'batch_code': 'SH-2026-01',
        'mfg_date': '10 Jan 2026',
        'expiry_date': '10 Jan 2027',
        'is_authentic': true,
        'status': 'real',
      },
      {
        'product_code': 'TS-REAL-1002',
        'product_name': 'Dudh Bari UHT Milk 1L',
        'brand': 'Dudh Bari Dairy Co.',
        'batch_code': 'DB-2026-02',
        'mfg_date': '05 Feb 2026',
        'expiry_date': '05 Aug 2026',
        'is_authentic': true,
        'status': 'real',
      },
      {
        'product_code': 'TS-REAL-1003',
        'product_name': 'FreshLeaf Premium Tea 500g',
        'brand': 'Sylhet Tea Estates Ltd.',
        'batch_code': 'FL-2026-03',
        'mfg_date': '15 Mar 2026',
        'expiry_date': '15 Mar 2028',
        'is_authentic': true,
        'status': 'real',
      },
      {
        'product_code': 'TS-FAKE-2001',
        'product_name': 'Komol Beauty Cream 50g',
        'brand': 'Komol Cosmetics',
        'batch_code': 'KM-9921-FAKE',
        'mfg_date': '02 Aug 2026',
        'expiry_date': '02 Aug 2028',
        'is_authentic': false,
        'status': 'fake',
      },
      {
        'product_code': 'TS-FAKE-2002',
        'product_name': 'PureDrop Honey 250g',
        'brand': 'Unverified Bottler',
        'batch_code': 'PD-0044-FAKE',
        'mfg_date': '12 Sep 2026',
        'expiry_date': '12 Sep 2027',
        'is_authentic': false,
        'status': 'fake',
      },
    ];

    for (final row in seedRows.take(3)) {
      final result = repo.evaluateProductRow(
        row,
        code: row['product_code'] as String,
        mode: ScanMode.qrCode,
      );
      expect(result.verdict, ScanVerdict.genuine);
      expect(result.code, row['product_code']);
    }

    for (final row in seedRows.skip(3)) {
      final result = repo.evaluateProductRow(
        row,
        code: row['product_code'] as String,
        mode: ScanMode.manual,
      );
      expect(result.verdict, ScanVerdict.suspicious);
      expect(result.code, row['product_code']);
    }

    final unknown = repo.evaluateProductRow(
      null,
      code: 'UNKNOWN-9999',
      mode: ScanMode.manual,
    );
    expect(unknown.verdict, ScanVerdict.notRegistered);
    expect(unknown.code, 'UNKNOWN-9999');
  });
}
