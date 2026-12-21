import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:truescan/main.dart';
import 'package:truescan/models/scan_record.dart';
import 'package:truescan/widgets/scan_viewfinder.dart';

import 'fakes/in_memory_services.dart';

void main() {
  testWidgets(
    'welcome guest scan opens the camera and verifies without saving history',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final verification = InMemoryVerificationRepository();
      final controller = createTestController(
        verificationRepository: verification,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(TrueScanApp(controller: controller));

      final guestButton = find.byKey(const Key('welcome_customer_verify'));
      await tester.ensureVisible(guestButton);
      await tester.tap(guestButton);
      await tester.pumpAndSettle();

      expect(find.text('Guest verification'), findsOneWidget);
      expect(find.byKey(const Key('scan_mode_barcode')), findsNothing);
      expect(find.byKey(const Key('nav_tab_others')), findsNothing);
      final viewfinder = find.byType(ScanViewfinder);
      final camera = tester.widget<ScanViewfinder>(viewfinder);
      expect(camera.isCameraActive, isTrue);
      expect(camera.scanMode, ScanMode.qrCode);

      camera.onCodeDetected!('TS-REAL-1001', ScanMode.qrCode);
      await tester.pumpAndSettle();
      expect(find.text('Verified Authentic'), findsOneWidget);
      expect(find.text('Shuddho Soybean Oil 5L'), findsOneWidget);

      final scanAgain = find.byKey(const Key('scan_another_button'));
      await tester.ensureVisible(scanAgain);
      await tester.tap(scanAgain);
      await tester.pumpAndSettle();
      tester.widget<ScanViewfinder>(viewfinder).onCodeDetected!(
        'TS-UNREGISTERED-QA',
        ScanMode.qrCode,
      );
      await tester.pumpAndSettle();
      expect(find.text('Not Registered'), findsOneWidget);
      expect(find.text('Shuddho Soybean Oil 5L'), findsNothing);
      expect(find.text('Report Counterfeit Product'), findsNothing);
      expect((await verification.getRecentScans()).dataOrNull, isEmpty);
      expect(controller.lastScanResult, isNull);
      expect(controller.hasActiveSession, isFalse);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(guestButton, findsOneWidget);
      expect(find.byTooltip('Open TrueScan Help'), findsOneWidget);
      expect(find.byKey(const Key('welcome_sign_in')), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.windows}),
  );
}
