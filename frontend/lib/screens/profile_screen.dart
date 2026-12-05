import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../widgets/skeleton_box.dart';
import 'welcome_screen.dart';

/// Profile & Seller Badges screen matching the TrueScan Figma layout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final profile = controller.profileState.valueOrNull;
    if (controller.profileState.isLoading && profile == null) {
      return const SingleChildScrollView(child: ProfileSkeletonView());
    }

    final resolved = profile ?? _fallbackProfile;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
      children: [
        _ProfileGradientHeader(
          profile: resolved,
          onSettingsTap: () => _showRoleSwitchSheet(context),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Your badges',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${resolved.earnedBadgesCount} of ${resolved.totalBadgesCount}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: resolved.badges.map((badge) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: badge == resolved.badges.last ? 0 : 10,
                ),
                child: _BadgeCard(badge: badge),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        _ContactInfoCard(profile: resolved),
        const SizedBox(height: 22),
        const Text(
          'Settings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Row(
            children: [
              _SettingsTile(
                icon: Icons.person_outline_rounded,
                label: 'Account',
                bg: AppColors.surfaceSoftBlue,
                fg: AppColors.primaryDark,
                onTap: () => _showRoleSwitchSheet(context),
              ),
              _SettingsTile(
                icon: Icons.notifications_none_rounded,
                label: 'Alerts',
                bg: AppColors.amberSoft,
                fg: AppColors.amberDark,
                onTap: () =>
                    _showFeedback(context, 'Alert thresholds: 7 days before expiry'),
              ),
              _SettingsTile(
                icon: Icons.lock_outline_rounded,
                label: 'Security',
                bg: AppColors.mintSoft,
                fg: AppColors.teal,
                onTap: () =>
                    _showFeedback(context, 'Biometric & PIN lock ready for Phase 2'),
              ),
              _SettingsTile(
                icon: Icons.language_rounded,
                label: 'Language',
                bg: AppColors.surfaceSoftBlue,
                fg: AppColors.primaryDark,
                onTap: () =>
                    _showFeedback(context, 'Active language: English (Bangla soon)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          key: const Key('profile_sign_out_btn'),
          onPressed: () async {
            await controller.signOut();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(
                builder: (_) => WelcomeScreen(controller: controller),
              ),
              (route) => false,
            );
          },
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Sign Out / Switch Account'),
        ),
      ],
    );
  }

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showRoleSwitchSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Switch workspace role',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ...UserRole.values.map(
              (role) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(role.icon, color: AppColors.primaryDark),
                title: Text(
                  role.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(role.subtitle),
                trailing: controller.selectedRole == role
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.teal,
                      )
                    : null,
                onTap: () async {
                  await controller.selectRole(role);
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileGradientHeader extends StatelessWidget {
  const _ProfileGradientHeader({
    required this.profile,
    required this.onSettingsTap,
  });

  final UserProfile profile;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: AppColors.blueToTealGradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profile',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onSettingsTap,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                  child: const Icon(Icons.tune_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.mintSurface,
                    width: 3,
                  ),
                ),
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    profile.initials,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            profile.fullName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${profile.shopName} · ${profile.locationLabel}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome,
                  color: AppColors.mintSurface,
                  size: 15,
                ),
                const SizedBox(width: 6),
                Text(
                  profile.tierLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeaderStatBox(value: '${profile.scansCount}', label: 'Scans'),
              const SizedBox(width: 10),
              _HeaderStatBox(
                value: '${profile.reportsCount}',
                label: 'Reports',
              ),
              const SizedBox(width: 10),
              _HeaderStatBox(
                value: profile.lossAvoidedLabel,
                label: 'Loss avoided',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStatBox extends StatelessWidget {
  const _HeaderStatBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});

  final SellerBadge badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: badge.color,
            child: Icon(badge.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            badge.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            badge.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactInfoCard extends StatelessWidget {
  const _ContactInfoCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          _ContactRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: profile.phone,
          ),
          const SizedBox(height: 14),
          _ContactRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: profile.email,
          ),
          const SizedBox(height: 14),
          _ContactRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: profile.address,
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.textSecondary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: fg, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const UserProfile _fallbackProfile = UserProfile(
  id: 'usr-rahim-01',
  initials: 'RH',
  greetingName: 'Rahim',
  fullName: 'Rahim Hossain',
  shopName: 'Rahim General Store',
  locationLabel: 'Mirpur 10',
  tierLabel: 'Trusted Seller · Level 3',
  role: UserRole.retailer,
  scansCount: 312,
  reportsCount: 6,
  lossAvoidedLabel: 'Tk 18k',
  phone: '+880 1712-345678',
  email: 'rahim.store@gmail.com',
  address: 'House 12, Road 5, Mirpur 10, Dhaka',
  earnedBadgesCount: 3,
  totalBadgesCount: 8,
  badges: [],
);
