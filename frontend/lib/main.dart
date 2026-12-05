import 'package:material_ui/material_ui.dart';
import 'controllers/app_controller.dart';
import 'core/theme/app_theme.dart';
import 'screens/welcome_screen.dart';

final AppController _sharedController = AppController.createMock();

void main() {
  runApp(const TrueScanApp());
}

/// Minimal stateless root widget for instant first-frame launch and fast Hot Reload.
class TrueScanApp extends StatelessWidget {
  const TrueScanApp({super.key, this.controller});

  final AppController? controller;

  @override
  Widget build(BuildContext context) {
    final activeController = controller ?? _sharedController;
    return MaterialApp(
      title: 'TrueScan',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: WelcomeScreen(controller: activeController),
    );
  }
}
