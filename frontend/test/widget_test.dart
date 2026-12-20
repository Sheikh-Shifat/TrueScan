import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truescan/controllers/app_controller.dart';
import 'package:truescan/main.dart';
import 'package:truescan/models/scan_record.dart';
import 'package:truescan/screens/authenticate_screen.dart';

void main() {
  testWidgets('WelcomeScreen renders and Customer Sign Up validates & enters shell', (
    tester,
  ) async {
    final controller = AppController.createMock();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    expect(
      find.text('Verify FMCG Authenticity & Manage Smart Shop Inventory'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('welcome_get_started')), findsOneWidget);
    expect(find.byKey(const Key('welcome_sign_in')), findsOneWidget);
    expect(find.byKey(const Key('welcome_quick_scan')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('welcome_get_started')));
    await tester.tap(find.byKey(const Key('welcome_get_started')));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('auth_role_customer')));
    await tester.tap(find.byKey(const Key('auth_role_customer')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('sign_up_submit')));
    await tester.tap(find.byKey(const Key('sign_up_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('sign_up_name')),
      'Amina Rahman',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_email')),
      'amina@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_phone')),
      '+880 1819-654321',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_password')),
      'safe-pass-123',
    );

    await tester.ensureVisible(find.byKey(const Key('sign_up_submit')));
    await tester.tap(find.byKey(const Key('sign_up_submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Assalamu alaikum, Amina'), findsOneWidget);
    expect(find.text('Personal Shopper Account'), findsOneWidget);
  });

  testWidgets('Retailer Sign Up opens Shop Owner Home Dashboard', (
    tester,
  ) async {
    final controller = AppController.createMock();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    await tester.ensureVisible(find.byKey(const Key('welcome_get_started')));
    await tester.tap(find.byKey(const Key('welcome_get_started')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('auth_role_retailer')));
    await tester.tap(find.byKey(const Key('auth_role_retailer')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign_up_shop_name')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('sign_up_autofill_demo')));
    await tester.tap(find.byKey(const Key('sign_up_autofill_demo')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('sign_up_submit')));
    await tester.tap(find.byKey(const Key('sign_up_submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Assalamu alaikum, Rahim'), findsOneWidget);
    expect(find.text('Rahim General Store'), findsOneWidget);
    expect(find.text('95%'), findsOneWidget);
  });

  testWidgets('Admin Sign In requires access code and enters Admin workspace', (
    tester,
  ) async {
    final controller = AppController.createMock();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    await tester.ensureVisible(find.byKey(const Key('welcome_sign_in')));
    await tester.tap(find.byKey(const Key('welcome_sign_in')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('auth_role_admin')));
    await tester.tap(find.byKey(const Key('auth_role_admin')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign_in_admin_code')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('sign_in_autofill_demo')));
    await tester.tap(find.byKey(const Key('sign_in_autofill_demo')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('sign_in_submit')));
    await tester.tap(find.byKey(const Key('sign_in_submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Assalamu alaikum, Tariq'), findsOneWidget);
    expect(find.text('TrueScan Compliance Ops'), findsOneWidget);
  });

  testWidgets('Quick Scan Demo opens Authenticate and verifies mock scan', (
    tester,
  ) async {
    final controller = AppController.createMock();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    await tester.ensureVisible(find.byKey(const Key('welcome_quick_scan')));
    await tester.tap(find.byKey(const Key('welcome_quick_scan')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Authenticate'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('mock_scan_suspicious')),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('mock_scan_suspicious')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('scan_result_card')), findsOneWidget);
    expect(find.text('Komol Beauty Cream 50g'), findsOneWidget);
    expect(find.text('Suspicious Warning'), findsOneWidget);
  });

  testWidgets('Floating navigation switches tabs and wide layout renders rail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppController.createMock();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    await tester.ensureVisible(find.byKey(const Key('welcome_dashboard_demo')));
    await tester.tap(find.byKey(const Key('welcome_dashboard_demo')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav_tab_others')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Shop tools'), findsOneWidget);
    expect(find.text('1,248'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_tab_profile')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Rahim Hossain'), findsOneWidget);
    expect(find.text('Fake Buster'), findsOneWidget);
  });

  testWidgets('QR Code / Barcode / Open scanner activates live camera and verifies real decoded code', (
    tester,
  ) async {
    final controller = AppController.createMock();
    controller.prepareShellEntry(initialTab: 1);

    void Function(String code, ScanMode mode)? triggerDetect;
    ScanMode? lastCameraMode;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => AuthenticateScreen(
              controller: controller,
              liveCameraBuilder: ({
                required scanMode,
                required onDetected,
                required onClose,
                required onSwitchToManual,
              }) {
                lastCameraMode = scanMode;
                triggerDetect = onDetected;
                return Container(
                  key: const Key('fake_live_camera_view'),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Camera Active: ${scanMode.label}'),
                      TextButton(
                        key: const Key('fake_close_camera'),
                        onPressed: onClose,
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Initially camera is idle until user taps QR Code / Barcode / Open scanner.
    expect(find.byKey(const Key('fake_live_camera_view')), findsNothing);
    expect(find.byKey(const Key('open_scanner_button')), findsOneWidget);

    // Tapping QR Code tile immediately opens the live camera in QR mode.
    await tester.tap(find.byKey(const Key('scan_mode_qr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsOneWidget);
    expect(lastCameraMode, ScanMode.qrCode);

    // Simulate a real QR code being decoded by the camera.
    triggerDetect!.call('https://truescan.example/batch-42', ScanMode.qrCode);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Camera closes automatically and verification result displays the exact decoded payload.
    expect(find.byKey(const Key('fake_live_camera_view')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('scan_result_card')),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('scan_result_card')), findsOneWidget);
    expect(find.text('https://truescan.example/batch-42'), findsOneWidget);

    // Scroll back up to mode tiles and tap Barcode tile to open live camera in Barcode mode.
    await tester.scrollUntilVisible(
      find.byKey(const Key('scan_mode_barcode')),
      -200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('scan_mode_barcode')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsOneWidget);
    expect(lastCameraMode, ScanMode.barcode);

    // Tapping Manual closes the live camera and shows the manual text field.
    await tester.tap(find.byKey(const Key('scan_mode_manual')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsNothing);
    expect(find.byKey(const Key('manual_code_input')), findsOneWidget);

    // Switching back to QR mode and then navigating away from tab 1 closes the camera.
    await tester.tap(find.byKey(const Key('scan_mode_qr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsOneWidget);

    controller.setTab(0);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsNothing);
  });
}
