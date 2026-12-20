import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../widgets/floating_nav_bar.dart';
import 'authenticate_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'shop_tools_screen.dart';
import 'welcome_screen.dart';

/// Role-based responsive shell for TrueScan.
///
/// - **Customer (`UserRole.customer`)**: Focused verification-only shell with
///   QR Code Scan and Text Code Verification (no shop dashboard or inventory).
/// - **Retailer / Admin**: Full 4-tab workspace backed by live Supabase Postgres.
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key, required this.controller});

  final AppController controller;

  static const double _desktopBreakpoint = 840;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.selectedRole == UserRole.customer) {
          return _CustomerVerificationShell(
            controller: controller,
            onExit: () => _returnToWelcome(context),
          );
        }

        final activeIndex = controller.activeTabIndex;
        final activated = controller.activatedTabs;

        Widget buildTab(int index, Widget Function() builder) {
          if (!activated.contains(index) && activeIndex != index) {
            return const SizedBox.shrink();
          }
          return builder();
        }

        final pages = IndexedStack(
          index: activeIndex,
          children: [
            buildTab(0, () => HomeScreen(controller: controller)),
            buildTab(1, () => AuthenticateScreen(controller: controller)),
            buildTab(2, () => ShopToolsScreen(controller: controller)),
            buildTab(3, () => ProfileScreen(controller: controller)),
          ],
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= _desktopBreakpoint) {
              return Scaffold(
                backgroundColor: AppColors.background,
                body: SafeArea(
                  child: Row(
                    children: [
                      _DesktopSideRail(
                        controller: controller,
                        currentIndex: activeIndex,
                        onSelect: controller.setTab,
                        onBackToWelcome: () => _returnToWelcome(context),
                      ),
                      const VerticalDivider(
                        width: 1,
                        color: AppColors.borderSoft,
                      ),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: pages,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Scaffold(
              backgroundColor: AppColors.background,
              body: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: pages,
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 16 + MediaQuery.paddingOf(context).bottom * 0.4,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: FloatingNavBar(
                            currentIndex: activeIndex,
                            onTap: controller.setTab,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _returnToWelcome(BuildContext context) async {
    if (controller.hasActiveSession) {
      await controller.signOut();
    }
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => WelcomeScreen(controller: controller),
      ),
      (route) => false,
    );
  }
}

/// Dedicated Customer role shell: strictly QR Code Scan & Text Code Verification.
class _CustomerVerificationShell extends StatelessWidget {
  const _CustomerVerificationShell({
    required this.controller,
    required this.onExit,
  });

  final AppController controller;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final profile = controller.profileState.valueOrNull;
    final subtitle = profile != null
        ? 'Signed in as ${profile.fullName}'
        : 'QR Code Scan & Text Code Verification';

    return Scaffold(
      key: const Key('customer_verification_shell'),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: AppColors.blueToTealGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TrueScan · Customer',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              key: const Key('customer_exit_btn'),
              onPressed: onExit,
              icon: const Icon(Icons.logout_rounded, size: 17),
              label: Text(controller.hasActiveSession ? 'Sign Out' : 'Exit'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: AuthenticateScreen(
              controller: controller,
              customerOnly: true,
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopSideRail extends StatelessWidget {
  const _DesktopSideRail({
    required this.controller,
    required this.currentIndex,
    required this.onSelect,
    required this.onBackToWelcome,
  });

  final AppController controller;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onBackToWelcome;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 236,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: AppColors.blueToTealGradient,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TrueScan',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      controller.profileState.valueOrNull?.shopName ??
                          'TrueScan Workspace',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoftBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  controller.selectedRole.icon,
                  size: 16,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${controller.selectedRole.shortLabel} Mode',
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          ...List.generate(trueScanDestinations.length, (index) {
            final item = trueScanDestinations[index];
            final selected = index == currentIndex;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelect(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primaryDark
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 20,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: onBackToWelcome,
            icon: const Icon(Icons.logout_rounded, size: 17),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
