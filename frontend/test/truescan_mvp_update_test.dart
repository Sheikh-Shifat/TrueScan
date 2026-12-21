import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:truescan/core/config/supabase_config.dart';
import 'package:truescan/models/product_item.dart';
import 'package:truescan/models/scan_record.dart';
import 'package:truescan/screens/authenticate_screen.dart';
import 'package:truescan/screens/shop_tools_screen.dart';
import 'package:truescan/services/cache/memory_cache.dart';
import 'package:truescan/services/network/api_client.dart';
import 'package:truescan/services/supabase/supabase_verification_repository.dart';

import 'fakes/in_memory_services.dart';

void main() {
  test('expiry calculation uses calendar days and validates dates', () {
    final today = DateTime(2026, 12, 21);
    expect(
      ProductItem.calculateDaysUntilExpiry('2027-02-13', today: today),
      54,
    );
    expect(
      ProductItem.calculateDaysUntilExpiry('13 Feb 2027', today: today),
      54,
    );
    expect(
      ProductItem.calculateDaysUntilExpiry('21 Dec 2026', today: today),
      0,
    );
    expect(
      ProductItem.calculateDaysUntilExpiry('20 Dec 2026', today: today),
      -1,
    );
    expect(
      ProductItem.calculateDaysUntilExpiry('2027-02-30', today: today),
      isNull,
    );
    expect(ProductItem.calculateStockStatus(-1, 20, 10), StockStatus.expired);
    expect(
      ProductItem.calculateStockStatus(0, 20, 10),
      StockStatus.expiringSoon,
    );
    expect(ProductItem.calculateStockStatus(8, 5, 10), StockStatus.lowStock);
    expect(ProductItem.calculateStockStatus(8, 20, 10), StockStatus.healthy);
  });

  test(
    'expiry rolls over by calendar day across month and year boundaries',
    () {
      const expiry = '1 January 2028';
      expect(
        ProductItem.calculateDaysUntilExpiry(
          expiry,
          today: DateTime(2027, 9, 1),
        ),
        122,
      );
      expect(
        ProductItem.calculateDaysUntilExpiry(
          expiry,
          today: DateTime(2027, 12, 27),
        ),
        5,
      );
      expect(
        ProductItem.calculateDaysUntilExpiry(
          expiry,
          today: DateTime(2027, 12, 31, 23, 59),
        ),
        1,
      );
      expect(
        ProductItem.calculateDaysUntilExpiry(
          expiry,
          today: DateTime(2028, 1, 1, 23, 59),
        ),
        0,
      );
      expect(
        ProductItem.calculateDaysUntilExpiry(
          expiry,
          today: DateTime(2028, 1, 2),
        ),
        -1,
      );
      expect(
        ProductItem.parseExpiryDate('2028-02-29'),
        DateTime.utc(2028, 2, 29),
      );
      expect(ProductItem.parseExpiryDate('2027-02-29'), isNull);
      expect(ProductItem.parseExpiryDate(''), isNull);
      expect(
        ProductItem.calculateStockStatus(null, 20, 10),
        StockStatus.healthy,
      );
      expect(
        ProductItem.calculateStockStatus(7, 20, 10),
        StockStatus.expiringSoon,
      );
    },
  );

  test('demo registry rows remain genuine on repeated scans with details', () {
    final repo = SupabaseVerificationRepository(
      apiClient: ApiClient(cache: MemoryCache()),
      client: SupabaseClient(SupabaseConfig.url, SupabaseConfig.publishableKey),
    );
    for (var i = 0; i < 2; i++) {
      final result = repo.evaluateProductRow(
        {
          'product_code': 'TS-DEMO-A301EC7D8C225E6F65A2',
          'product_name': 'Junior Horlicks (500g)',
          'is_authentic': true,
          'status': 'real',
          'product_details': {'MRP': 'BDT 550', 'Demo data': 'Test only'},
        },
        code: 'TS-DEMO-A301EC7D8C225E6F65A2',
        mode: ScanMode.qrCode,
      );
      expect(result.verdict, ScanVerdict.genuine);
      expect(result.productDetails['MRP'], 'BDT 550');
      expect(
        result.copyWith(reported: true).productDetails,
        result.productDetails,
      );
    }
    for (var i = 0; i < 2; i++) {
      final result = repo.evaluateProductRow(
        {
          'product_code': 'TS-DEMO-661260043311B97CEDF1',
          'product_name': 'Nivea Lavender Body Lotion 5 in 1',
          'is_authentic': true,
          'status': 'real',
          'product_details': {'MRP': 'BDT 1,625', 'Demo data': 'Test only'},
        },
        code: 'TS-DEMO-661260043311B97CEDF1',
        mode: ScanMode.qrCode,
      );
      expect(result.verdict, ScanVerdict.genuine);
      expect(result.productDetails['MRP'], 'BDT 1,625');
      expect(
        result.copyWith(reported: true).productDetails,
        result.productDetails,
      );
    }
    for (var i = 0; i < 2; i++) {
      final result = repo.evaluateProductRow(
        {
          'product_code': 'TS-DEMO-6C9EE2904128817F7D20',
          'product_name': 'Prima 2 Powder Milk (400g)',
          'is_authentic': true,
          'status': 'real',
          'product_details': {'MRP': 'BDT 870', 'Demo data': 'Test only'},
        },
        code: 'TS-DEMO-6C9EE2904128817F7D20',
        mode: ScanMode.qrCode,
      );
      expect(result.verdict, ScanVerdict.genuine);
      expect(result.productDetails['MRP'], 'BDT 870');
      expect(
        result.copyWith(reported: true).productDetails,
        result.productDetails,
      );
    }
  });

  testWidgets(
    'customer QR result shows demo details and handles a failed lookup',
    (tester) async {
      tester.view.physicalSize = const Size(460, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final verification = _PendingVerificationRepository();
      final controller = createTestController(
        verificationRepository: verification,
      );
      addTearDown(controller.dispose);
      void Function(String, ScanMode)? detectCode;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => AuthenticateScreen(
                controller: controller,
                customerOnly: true,
                liveCameraBuilder:
                    ({
                      required scanMode,
                      required onDetected,
                      required onClose,
                      required onSwitchToManual,
                    }) {
                      detectCode = onDetected;
                      return const SizedBox(height: 150);
                    },
              ),
            ),
          ),
        ),
      );

      const code = 'TS-DEMO-661260043311B97CEDF1';
      const bsti =
          'BDS 1382 (Skin Creams & Lotions) – CM License No: 8932/G-2026';
      final scanner = find.byKey(const Key('scan_mode_qr'));
      await tester.tap(scanner);
      await tester.pumpAndSettle();
      detectCode!(code, ScanMode.qrCode);
      await tester.pump();
      expect(controller.isScanning, isTrue);
      expect(find.text('Verifying pack...'), findsAtLeastNWidgets(1));

      verification.pending.complete(
        const ApiSuccess(
          ScanRecord(
            id: 'demo-scan',
            productName: 'Nivea Lavender Body Lotion 5 in 1',
            brand: 'Nivea',
            code: code,
            batchCode: 'NVT60922K',
            mfgDate: '10 Apr 2026',
            expiryDate: '09 Apr 2029',
            verdict: ScanVerdict.genuine,
            timeLabel: 'Just now',
            mode: ScanMode.qrCode,
            anomalyNote: 'Demo registry match only.',
            productDetails: {
              'MRP': 'BDT 1,625',
              'Manufacturing Company': 'Nivea Thailand',
              'Imported From': 'Thailand',
              'Importer': 'Bengal Global Traders Ltd.',
              'BSTI License / Standard': bsti,
              'Demo data': 'Provided for demonstration only.',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('scan_result_card')),
        200,
        scrollable: scrollable,
      );
      for (final label in [
        'Demo Registry Match',
        'Nivea Lavender Body Lotion 5 in 1',
        'NVT60922K',
        '10 Apr 2026 → 09 Apr 2029',
        'BDT 1,625',
        'Nivea Thailand',
        'Thailand',
        'Bengal Global Traders Ltd.',
        bsti,
        'Provided for demonstration only.',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(scanner, -200, scrollable: scrollable);
      await tester.tap(scanner);
      await tester.pumpAndSettle();
      verification.pending = Completer<Result<ScanRecord>>();
      detectCode!(code, ScanMode.qrCode);
      verification.pending.complete(
        const ApiFailure(
          ApiException(message: 'Unable to reach the product registry'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unable to reach the product registry'), findsOneWidget);
      expect(controller.isScanning, isFalse);
    },
  );

  testWidgets('retailer can enter and refresh an inventory expiry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = createTestController();
    addTearDown(controller.dispose);
    await controller.ensureTabLoaded(2);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => ShopToolsScreen(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final addProduct = find.text('Add product');
    await tester.ensureVisible(addProduct);
    await tester.tap(addProduct);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name'),
      'Expiry test stock',
    );
    final expiryField = find.widgetWithText(
      TextFormField,
      'Expiry date (YYYY-MM-DD)',
    );
    await tester.enterText(expiryField, '2028-02-30');
    final save = find.text('Save Product');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid expiry date.'), findsOneWidget);

    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    await tester.enterText(
      expiryField,
      tomorrow.toIso8601String().split('T').first,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(controller.inventoryState.valueOrNull?.single.daysUntilExpiry, 1);
    await controller.ensureTabLoaded(2, forceRefresh: true);
    await tester.pumpAndSettle();
    final inventory = find.byKey(const Key('shop_tools_search_btn'));
    await tester.ensureVisible(inventory);
    await tester.tap(inventory);
    await tester.pumpAndSettle();
    expect(find.text('Expiry test stock'), findsOneWidget);
    expect(find.textContaining('1 day left'), findsOneWidget);
  });
}

class _PendingVerificationRepository extends InMemoryVerificationRepository {
  Completer<Result<ScanRecord>> pending = Completer<Result<ScanRecord>>();

  @override
  Future<Result<ScanRecord>> verifyCode({
    required String code,
    required ScanMode mode,
    bool saveHistory = true,
  }) => pending.future;
}
