import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';

/// Destination descriptor for the floating pill navigation bar and desktop rail.
@immutable
class NavDestinationItem {
  const NavDestinationItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

const List<NavDestinationItem> trueScanDestinations = [
  NavDestinationItem(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  NavDestinationItem(
    label: 'Scan',
    icon: Icons.qr_code_scanner_rounded,
    activeIcon: Icons.qr_code_scanner_rounded,
  ),
  NavDestinationItem(
    label: 'Others',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
  ),
  NavDestinationItem(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
  ),
];

/// Figma-inspired royal blue floating pill bottom navigation bar with
/// a crisp white pill highlight for the active destination.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.30),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(trueScanDestinations.length, (index) {
          final item = trueScanDestinations[index];
          final selected = index == currentIndex;
          return Expanded(
            flex: selected ? 2 : 1,
            child: Semantics(
              button: true,
              selected: selected,
              label: item.label,
              child: InkWell(
                key: Key('nav_tab_${item.label.toLowerCase()}'),
                borderRadius: BorderRadius.circular(28),
                onTap: () => onTap(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 210),
                  curve: Curves.easeOutCubic,
                  height: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 6),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 22,
                        color: selected ? AppColors.primaryDark : Colors.white,
                      ),
                      if (selected) ...[
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            item.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
