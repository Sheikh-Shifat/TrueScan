import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truescan/main.dart';
import 'package:truescan/models/scan_record.dart';
import 'package:truescan/screens/authenticate_screen.dart';
import 'fakes/in_memory_services.dart';

void main() {
  testWidgets('WelcomeScreen requires login, hides APK download on non-web, and has clean copy', (
    tester,
  ) async {
    final controller = createTestController();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    expect(find.text('Verify Products & Manage Shop Stock'), findsOneWidget);

    // No unauthenticated scan bypass and no Download APK button inside mobile app (!kIsWeb).
    expect(find.byKey(const Key('welcome_customer_verify')), findsNothing);
    expect(find.byKey(const Key('welcome_download_apk')), findsNothing);

    // No demo or AI/technical jargon on the welcome screen.
    expect(find.text('Quick Scan Demo'), findsNothing);
    expect(find.text('Dashboard Preview'), findsNothing);
    expect(find.text('Supabase Realtime'), findsNothing);
    expect(find.text('FMCG Authenticity & Smart Shop OS'), findsNothing);
    expect(find.text('Asol or Fake? Check in 2 seconds'), findsNothing);

    expect(find.byKey(const Key('welcome_get_started')), findsOneWidget);
    expect(find.byKey(const Key('welcome_sign_in')), findsOneWidget);
  });

  testWidgets('Customer Sign In opens QR Code Scan & Text Code verification only (no shop tabs)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = createTestController();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    // Customer must sign in before scanning.
    await tester.tap(find.byKey(const Key('welcome_sign_in')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign_in_github_btn')), findsNothing);
    expect(find.byKey(const Key('sign_in_admin_code')), findsNothing);
    expect(find.byKey(const Key('sign_in_forgot_password')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('sign_in_email')),
      'amina@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('sign_in_password')),
      'safe-pass-123',
    );
    await tester.tap(find.byKey(const Key('sign_in_submit')));
    await tester.pumpAndSettle();

    // Customer enters the dedicated verification-only shell.
    expect(find.byKey(const Key('customer_verification_shell')), findsOneWidget);
    expect(find.text('Verify Product'), findsOneWidget);

    // No Shop Home, Shop Tools, Barcode tile, or mock scan triggers.
    expect(find.byKey(const Key('nav_tab_home')), findsNothing);
    expect(find.byKey(const Key('nav_tab_others')), findsNothing);
    expect(find.byKey(const Key('scan_mode_barcode')), findsNothing);
    expect(find.byKey(const Key('mock_scan_genuine')), findsNothing);

    // Only QR Code Scan & Text Code tiles are shown.
    expect(find.byKey(const Key('scan_mode_qr')), findsOneWidget);
    expect(find.byKey(const Key('scan_mode_manual')), findsOneWidget);

    // Switch to Text Code and verify a REAL product code.
    await tester.ensureVisible(find.byKey(const Key('scan_mode_manual')));
    await tester.tap(find.byKey(const Key('scan_mode_manual')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('manual_code_input')));
    await tester.enterText(
      find.byKey(const Key('manual_code_input')),
      'TS-REAL-1001',
    );
    await tester.ensureVisible(find.byKey(const Key('manual_verify_btn')));
    await tester.tap(find.byKey(const Key('manual_verify_btn')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('scan_result_card')),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Verified Authentic'), findsOneWidget);
    expect(find.text('Shuddho Soybean Oil 5L'), findsOneWidget);

    // Verify a FAKE product code.
    await tester.scrollUntilVisible(
      find.byKey(const Key('manual_code_input')),
      -200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const Key('manual_code_input')),
      'TS-FAKE-2001',
    );
    await tester.ensureVisible(find.byKey(const Key('manual_verify_btn')));
    await tester.tap(find.byKey(const Key('manual_verify_btn')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('scan_result_card')),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Counterfeit Alert'), findsOneWidget);
    expect(find.text('Komol Beauty Cream 50g'), findsOneWidget);
  });

  testWidgets('Retailer Sign Up opens full Shop Owner workspace without demo auto-fill buttons', (
    tester,
  ) async {
    final controller = createTestController();
    await tester.pumpWidget(TrueScanApp(controller: controller));

    await tester.ensureVisible(find.byKey(const Key('welcome_role_retailer')));
    await tester.tap(find.byKey(const Key('welcome_role_retailer')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('welcome_get_started')));
    await tester.tap(find.byKey(const Key('welcome_get_started')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign_up_autofill_demo')), findsNothing);
    expect(find.byKey(const Key('sign_up_shop_name')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('sign_up_name')), 'Rahim Hossain');
    await tester.enterText(
      find.byKey(const Key('sign_up_email')),
      'rahim.store@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_phone')),
      '+880 1712-345678',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_shop_name')),
      'Rahim General Store',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_location')),
      'Mirpur 10, Dhaka',
    );
    await tester.enterText(
      find.byKey(const Key('sign_up_password')),
      'safe-pass-123',
    );

    await tester.ensureVisible(find.byKey(const Key('sign_up_submit')));
    await tester.tap(find.byKey(const Key('sign_up_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Assalamu alaikum, Rahim'), findsOneWidget);
    expect(find.text('Rahim General Store'), findsOneWidget);
  });

  testWidgets('Live QR Code camera activates, decodes real code, and closes cleanly on Text Code switch', (
    tester,
  ) async {
    final controller = createTestController();

    void Function(String code, ScanMode mode)? triggerDetect;
    ScanMode? lastCameraMode;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => AuthenticateScreen(
              controller: controller,
              customerOnly: true,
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
                  child: Text('Camera Active: ${scanMode.label}'),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('scan_mode_qr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsOneWidget);
    expect(lastCameraMode, ScanMode.qrCode);

    triggerDetect!.call('TS-REAL-1002', ScanMode.qrCode);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fake_live_camera_view')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('scan_result_card')),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Verified Authentic'), findsOneWidget);
    expect(find.text('Dudh Bari UHT Milk 1L'), findsOneWidget);
    expect(find.text('TS-REAL-1002'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('scan_mode_qr')),
      -200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('scan_mode_qr')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsOneWidget);

    await tester.tap(find.byKey(const Key('scan_mode_manual')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake_live_camera_view')), findsNothing);
    expect(find.byKey(const Key('manual_code_input')), findsOneWidget);
  });

  testWidgets('Sign Up email confirmation shows green notice banner with Resend & Go to Sign In', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = createTestController(requireEmailConfirmation: true);
    await tester.pumpWidget(TrueScanApp(controller: controller));

    await tester.tap(find.byKey(const Key('welcome_get_started')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth_role_customer')), findsOneWidget);
    expect(find.byKey(const Key('auth_role_retailer')), findsOneWidget);
    expect(find.byKey(const Key('auth_role_admin')), findsNothing);

    await tester.enterText(find.byKey(const Key('sign_up_name')), 'Amina Rahman');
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

    await tester.tap(find.byKey(const Key('sign_up_submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sign_up_notice_banner')), findsOneWidget);
    expect(find.byKey(const Key('sign_up_error_banner')), findsNothing);
    expect(find.byKey(const Key('sign_up_resend_btn')), findsOneWidget);
    expect(find.byKey(const Key('sign_up_go_sign_in_btn')), findsOneWidget);
  });
}
