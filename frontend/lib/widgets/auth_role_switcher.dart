import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';

/// Shared role accent helpers for Customer, Shop Owner / Retailer, and Admin.
Color roleAccentColor(UserRole role) {
  return switch (role) {
    UserRole.retailer => AppColors.primaryDark,
    UserRole.customer => AppColors.teal,
    UserRole.admin => AppColors.primaryDeep,
  };
}

/// 3-tab role switcher used across Sign In and Sign Up screens.
class AuthRoleSwitcher extends StatelessWidget {
  const AuthRoleSwitcher({
    super.key,
    required this.selectedRole,
    required this.onChanged,
    this.roles = UserRole.values,
  });

  final UserRole selectedRole;
  final ValueChanged<UserRole> onChanged;
  final List<UserRole> roles;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: roles.map((role) {
          final selected = role == selectedRole;
          final accent = roleAccentColor(role);
          return Expanded(
            child: InkWell(
              key: Key('auth_role_${role.name}'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => onChanged(role),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 170),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.06,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      role.icon,
                      size: 19,
                      color: selected ? accent : AppColors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      role.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? accent : AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Shared responsive scaffold for Sign In and Sign Up screens.
class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({
    super.key,
    required this.role,
    required this.title,
    required this.subtitle,
    required this.roleSelector,
    required this.form,
    required this.footer,
  });

  final UserRole role;
  final String title;
  final String subtitle;
  final Widget roleSelector;
  final Widget form;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final accent = roleAccentColor(role);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: AppColors.blueToTealGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'TrueScan',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: AppColors.borderSoft),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.04),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(role.icon, size: 14, color: accent),
                                const SizedBox(width: 6),
                                Text(
                                  role.label,
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        roleSelector,
                        const SizedBox(height: 20),
                        form,
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  footer,
                  const SizedBox(height: 10),
                  const Text(
                    'Live Supabase Auth & Postgres RBAC',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? validateAuthEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email address';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

String? validateAuthPassword(String? value) {
  if (value == null || value.length < 8) {
    return 'Password must be at least 8 characters';
  }
  return null;
}
