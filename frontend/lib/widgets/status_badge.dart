import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';

/// Compact rounded badge pill for metrics, alerts, and trust indicators.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shield icon badge styled per [ScanVerdict] matching the Figma list items.
class VerdictIconBadge extends StatelessWidget {
  const VerdictIconBadge({super.key, required this.verdict, this.size = 44});

  final ScanVerdict verdict;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (verdict) {
      ScanVerdict.genuine => (
        AppColors.mintSoft,
        AppColors.mintText,
        Icons.verified_user_outlined,
      ),
      ScanVerdict.suspicious => (
        AppColors.amberTint,
        AppColors.amberDark,
        Icons.gpp_maybe_outlined,
      ),
      ScanVerdict.notRegistered => (
        AppColors.surfaceSoftBlue,
        AppColors.primaryDark,
        Icons.help_outline_rounded,
      ),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: fg, size: size * 0.5),
    );
  }
}
