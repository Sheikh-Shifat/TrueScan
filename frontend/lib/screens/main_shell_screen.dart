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

/// Responsive shell hosting the 4 main TrueScan destinations.
///
/// Uses an [IndexedStack] with lazy tab activation so switching tabs never
/// rebuilds already-mounted screens from scratch and preserves Hot Reload state.
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key, required this.controller});

  final AppController controller;

  static const double _desktopBreakpoint = 840;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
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

  void _returnToWelcome(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => WelcomeScreen(controller: controller),
      ),
      (route) => false,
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
                          'Rahim General Store',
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
            label: const Text('Welcome Screen'),
          ),
        ],
      ),
    );
  }
}
