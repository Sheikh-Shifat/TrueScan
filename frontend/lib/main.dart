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

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final controller = AppController.createSupabase();

  controller.onOAuthSignedIn = () {
    _rootNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MainShellScreen(controller: controller),
      ),
      (route) => false,
    );
  };

  _sharedController = controller;
  runApp(TrueScanApp(controller: controller));
}

/// Root widget for TrueScan wired directly to live Supabase Postgres.
class TrueScanApp extends StatelessWidget {
  const TrueScanApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final startInShell = controller.hasActiveSession;

    return MaterialApp(
      navigatorKey: identical(controller, _sharedController)
          ? _rootNavigatorKey
          : null,
      title: 'TrueScan',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: startInShell
          ? MainShellScreen(controller: controller)
          : WelcomeScreen(controller: controller),
    );
  }
}
