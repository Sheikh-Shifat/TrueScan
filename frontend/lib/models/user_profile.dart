import 'package:material_ui/material_ui.dart';

/// User role modes available in the TrueScan frontend skeleton.
enum UserRole { retailer, customer, admin }

extension UserRoleInfo on UserRole {
  String get label => switch (this) {
    UserRole.retailer => 'Shop Owner / Retailer',
    UserRole.customer => 'Customer',
    UserRole.admin => 'Admin',
  };

  String get shortLabel => switch (this) {
    UserRole.retailer => 'Retailer',
    UserRole.customer => 'Customer',
    UserRole.admin => 'Admin',
  };

  String get subtitle => switch (this) {
    UserRole.retailer => 'Verify stock, track expiry & protect trust score',
    UserRole.customer => 'Check product authenticity before buying',
    UserRole.admin => 'Review flagged anomalies & distributor trails',
  };

  IconData get icon => switch (this) {
    UserRole.retailer => Icons.storefront_rounded,
    UserRole.customer => Icons.shopping_bag_outlined,
    UserRole.admin => Icons.admin_panel_settings_outlined,
  };
}

/// Achievement badge displayed on the Profile screen.
@immutable
class SellerBadge {
  const SellerBadge({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.earned = true,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool earned;
}

/// Immutable profile model for the active user and store.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.initials,
    required this.greetingName,
    required this.fullName,
    required this.shopName,
    required this.locationLabel,
    required this.tierLabel,
    required this.role,
    required this.scansCount,
    required this.reportsCount,
    required this.lossAvoidedLabel,
    required this.phone,
    required this.email,
    required this.address,
    required this.earnedBadgesCount,
    required this.totalBadgesCount,
    required this.badges,
  });

  final String id;
  final String initials;
  final String greetingName;
  final String fullName;
  final String shopName;
  final String locationLabel;
  final String tierLabel;
  final UserRole role;
  final int scansCount;
  final int reportsCount;
  final String lossAvoidedLabel;
  final String phone;
  final String email;
  final String address;
  final int earnedBadgesCount;
  final int totalBadgesCount;
  final List<SellerBadge> badges;

  UserProfile copyWith({
    String? initials,
    String? greetingName,
    String? fullName,
    String? shopName,
    String? locationLabel,
    UserRole? role,
    int? scansCount,
    int? reportsCount,
    String? tierLabel,
    String? phone,
    String? email,
    String? address,
  }) {
    return UserProfile(
      id: id,
      initials: initials ?? this.initials,
      greetingName: greetingName ?? this.greetingName,
      fullName: fullName ?? this.fullName,
      shopName: shopName ?? this.shopName,
      locationLabel: locationLabel ?? this.locationLabel,
      tierLabel: tierLabel ?? this.tierLabel,
      role: role ?? this.role,
      scansCount: scansCount ?? this.scansCount,
      reportsCount: reportsCount ?? this.reportsCount,
      lossAvoidedLabel: lossAvoidedLabel,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      earnedBadgesCount: earnedBadgesCount,
      totalBadgesCount: totalBadgesCount,
      badges: badges,
    );
  }
}
