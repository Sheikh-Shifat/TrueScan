import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'controllers/app_controller.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_shell_screen.dart';
import 'screens/welcome_screen.dart';

AppController? _sharedController;
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var supabaseReady = false;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      supabaseReady = true;
    } catch (error) {
      debugPrint('Supabase init failed, falling back to mock mode: $error');
    }
  }

  final controller = supabaseReady
      ? AppController.createSupabase()
      : AppController.createMock();

  controller.onOAuthSignedIn = () {
    _rootNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShellScreen(controller: controller),
      ),
      (route) => false,
    );
  };

  _sharedController = controller;
  runApp(const TrueScanApp());
}

/// Minimal stateless root widget for instant first-frame launch and fast Hot Reload.
class TrueScanApp extends StatelessWidget {
  const TrueScanApp({super.key, this.controller});

  final AppController? controller;

  @override
  Widget build(BuildContext context) {
    final activeController =
        controller ?? (_sharedController ??= AppController.createMock());
    final startInShell = activeController.hasActiveSession;

    return MaterialApp(
      navigatorKey: controller == null ? _rootNavigatorKey : null,
      title: 'TrueScan',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: startInShell
          ? MainShellScreen(controller: activeController)
          : WelcomeScreen(controller: activeController),
    );
  }
}
