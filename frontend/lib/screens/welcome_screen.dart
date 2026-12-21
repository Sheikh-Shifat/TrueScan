import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../features/help_chat/help_chat.dart';
import '../models/user_profile.dart';
import 'authenticate_screen.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

/// Entry point for account flows and guest verification.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.controller});

  final AppController controller;

  static final Uri apkDownloadUri = Uri.parse(
    'https://github.com/Sheikh-Shifat/TrueScan/releases/latest/download/TrueScan-release.apk',
  );

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  void _openSignUp(UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SignUpScreen(
          controller: widget.controller,
          initialRole: role,
        ),
      ),
    );
  }

  void _openSignIn(UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SignInScreen(
          controller: widget.controller,
          initialRole: role,
        ),
      ),
    );
  }

  Future<void> _downloadAndroidApk() async {
    final launched = await launchUrl(
      WelcomeScreen.apkDownloadUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the APK download link.'),
        ),
      );
    }
  }

  void _openGuestScan() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Guest verification')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: AuthenticateScreen(
                  controller: widget.controller,
                  guest: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: const HelpChatLauncher(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 86),
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  final selectedRole = widget.controller.selectedRole;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _WelcomeBrandHeader(),
                      const SizedBox(height: 22),
                      const _HeroAccentCard(),
                      const SizedBox(height: 24),
                      const Text(
                        'Choose your account type',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _RoleSelectorGrid(
                        selectedRole: selectedRole,
                        onSelect: widget.controller.selectRole,
                      ),
                      const SizedBox(height: 20),
                      if (selectedRole != UserRole.admin) ...[
                        FilledButton.icon(
                          key: const Key('welcome_get_started'),
                          onPressed: () => _openSignUp(selectedRole),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            minimumSize: const Size.fromHeight(54),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 20,
                          ),
                          label: Text('Sign Up as ${selectedRole.shortLabel}'),
                        ),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        key: const Key('welcome_sign_in'),
                        onPressed: () => _openSignIn(selectedRole),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.border),
                          backgroundColor: AppColors.surface,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text('Sign In as ${selectedRole.shortLabel}'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('welcome_customer_verify'),
                        onPressed: _openGuestScan,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.teal,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                        label: const Text('Scan without signing in'),
                      ),
                      if (kIsWeb) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          key: const Key('welcome_download_apk'),
                          onPressed: _downloadAndroidApk,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.teal,
                            side: BorderSide(
                              color: AppColors.teal.withValues(alpha: 0.45),
                            ),
                            backgroundColor: AppColors.mintSoft.withValues(
                              alpha: 0.45,
                            ),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.android_rounded, size: 20),
                          label: const Text('Download Android App (APK)'),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeBrandHeader extends StatelessWidget {
  const _WelcomeBrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: AppColors.blueToTealGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.verified_user_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TrueScan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              Text(
                'Product Verification & Inventory',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroAccentCard extends StatelessWidget {
  const _HeroAccentCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.blueToTealGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Verify Products & Manage Shop Stock',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Scan QR codes or enter product codes to check authenticity before '
            'you buy or stock.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          const Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _HeroChip(icon: Icons.qr_code_2_rounded, text: 'QR Scan'),
              _HeroChip(icon: Icons.tag_rounded, text: 'Code Check'),
              _HeroChip(
                icon: Icons.inventory_2_outlined,
                text: 'Stock Tracking',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSelectorGrid extends StatelessWidget {
  const _RoleSelectorGrid({
    required this.selectedRole,
    required this.onSelect,
  });

  final UserRole selectedRole;
  final ValueChanged<UserRole> onSelect;

  @override
  Widget build(BuildContext context) {
    const orderedRoles = [
      UserRole.customer,
      UserRole.retailer,
      UserRole.admin,
    ];
    return Column(
      children: orderedRoles.map((role) {
        final selected = role == selectedRole;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            key: Key('welcome_role_${role.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => onSelect(role),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: selected ? AppColors.surfaceSoftBlue : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? AppColors.primaryDark : AppColors.border,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      role.icon,
                      size: 20,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          role.label,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          role == UserRole.customer
                              ? 'Scan QR codes & verify text codes'
                              : role.subtitle,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
