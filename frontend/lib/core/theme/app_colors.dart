import 'package:material_ui/material_ui.dart';

/// Design tokens derived from the TrueScan Figma UI screens.
abstract final class AppColors {
  // Surfaces & Backgrounds
  static const Color background = Color(0xFFF5F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF2FA);
  static const Color surfaceSoftBlue = Color(0xFFF1F5FD);

  // Typography & Borders
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSoft = Color(0xFFEDF2F7);

  // Brand Primary (Royal Blue)
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryDeep = Color(0xFF1E40AF);
  static const Color primaryTint = Color(0xFFDBEAFE);

  // Secondary (Deep Teal & Verified Green)
  static const Color teal = Color(0xFF0F766E);
  static const Color tealDark = Color(0xFF0D5C56);
  static const Color green = Color(0xFF15803D);
  static const Color mintSurface = Color(0xFFD1FAE5);
  static const Color mintSoft = Color(0xFFE6F7F1);
  static const Color mintText = Color(0xFF047857);

  // Warning (Amber / Gold)
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberDark = Color(0xFFD97706);
  static const Color amberTint = Color(0xFFFEF3C7);
  static const Color amberSoft = Color(0xFFFFFBEB);

  // Alert / Danger (Coral / Red)
  static const Color red = Color(0xFFDC2626);
  static const Color redLight = Color(0xFFEF4444);
  static const Color redTint = Color(0xFFFEE2E2);
  static const Color redSoft = Color(0xFFFEF2F2);

  // Gradients
  static const LinearGradient headerBlueGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
  );

  static const LinearGradient blueToTealGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1D4ED8), Color(0xFF0E7490), Color(0xFF0F766E)],
  );

  static const LinearGradient stockBlueGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
  );

  static const LinearGradient trackingTealGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F766E), Color(0xFF065F46)],
  );

  static const LinearGradient expiryAlertGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
  );

  static const LinearGradient warningCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
  );
}
