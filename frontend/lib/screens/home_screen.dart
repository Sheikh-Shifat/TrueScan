import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';
import '../models/shop_summary.dart';
import '../models/user_profile.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/status_badge.dart';
import '../widgets/trust_score_card.dart';
import '../widgets/weekly_scan_chart.dart';

/// Home Dashboard screen matching the TrueScan Figma layout.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summaryState.valueOrNull;
    if (controller.summaryState.isLoading && summary == null) {
      return const SingleChildScrollView(child: HomeSkeletonView());
    }

    final profile = controller.profileState.valueOrNull;
    final alerts = controller.alertsState.valueOrNull ?? const [];
    final recentScans = controller.recentScansState.valueOrNull ?? const [];
    final resolvedSummary = summary ?? _fallbackSummary;

    return RefreshIndicator(
      onRefresh: () => controller.ensureTabLoaded(0, forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
        children: [
          _TopTrustHeaderCard(
            profile: profile,
            summary: resolvedSummary,
            onNotificationTap: () => _showNotificationsSheet(context, alerts),
          ),
          const SizedBox(height: 16),
          _QuickScanBanner(
            scansThisWeek: resolvedSummary.scansThisWeek,
            onScanTap: () => controller.setTab(1),
          ),
          const SizedBox(height: 22),
          _SectionTitleRow(
            title: 'Needs attention',
            actionLabel: 'See all',
            onActionTap: () => controller.setTab(2),
          ),
          const SizedBox(height: 12),
          _NeedsAttentionRow(
            alerts: alerts,
            onAlertTap: (alert) => _showAlertDetail(context, alert),
          ),
          const SizedBox(height: 20),
          WeeklyScanChart(
            genuineTotal: resolvedSummary.genuineThisWeek,
            flaggedTotal: resolvedSummary.flaggedThisWeek,
            days: resolvedSummary.weeklyBars,
          ),
          const SizedBox(height: 22),
          _SectionTitleRow(
            title: 'Recent scans',
            actionLabel: 'View all',
            onActionTap: () => controller.setTab(1),
          ),
          const SizedBox(height: 12),
          _RecentScansCard(
            scans: recentScans,
            onScanTap: (scan) => _showScanDetail(context, scan),
          ),
        ],
      ),
    );
  }

  void _showNotificationsSheet(
    BuildContext context,
    List<AttentionAlert> alerts,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Shop alerts & updates',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ...alerts.map(
              (alert) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor:
                      alert.severity == AttentionSeverity.expiryDanger
                      ? AppColors.redTint
                      : AppColors.amberTint,
                  child: Icon(
                    alert.severity == AttentionSeverity.expiryDanger
                        ? Icons.schedule_rounded
                        : Icons.gpp_maybe_outlined,
                    color: alert.severity == AttentionSeverity.expiryDanger
                        ? AppColors.red
                        : AppColors.amberDark,
                  ),
                ),
                title: Text(
                  alert.productName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(alert.message),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAlertDetail(BuildContext context, AttentionAlert alert) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusBadge(
              label: alert.badgeLabel,
              backgroundColor: alert.severity == AttentionSeverity.expiryDanger
                  ? AppColors.redTint
                  : AppColors.amberTint,
              foregroundColor: alert.severity == AttentionSeverity.expiryDanger
                  ? AppColors.red
                  : AppColors.amberDark,
            ),
            const SizedBox(height: 12),
            Text(
              alert.productName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              alert.message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  controller.setTab(2);
                },
                child: const Text('Open Shop Tools'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showScanDetail(BuildContext context, ScanRecord scan) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                VerdictIconBadge(verdict: scan.verdict),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        scan.productName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${scan.brand} · ${scan.subtitleSummary}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoLine(label: 'Code', value: scan.code),
            _InfoLine(label: 'Batch', value: scan.batchCode),
            _InfoLine(label: 'Mfg / Exp', value: '${scan.mfgDate} → ${scan.expiryDate}'),
            if (scan.anomalyNote != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  scan.anomalyNote!,
                  style: const TextStyle(
                    color: AppColors.amberDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  controller.setTab(1);
                },
                child: const Text('Scan Another Product'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopTrustHeaderCard extends StatelessWidget {
  const _TopTrustHeaderCard({
    required this.profile,
    required this.summary,
    required this.onNotificationTap,
  });

  final UserProfile? profile;
  final ShopSummary summary;
  final VoidCallback onNotificationTap;

  @override
  Widget build(BuildContext context) {
    final initials = profile?.initials ?? 'RH';
    final greeting = profile?.greetingName ?? 'Rahim';
    final shopName = profile?.shopName ?? 'Rahim General Store';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        gradient: AppColors.headerBlueGradient,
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
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assalamu alaikum, $greeting',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      shopName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onNotificationTap,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 9,
                    right: 10,
                    child: CircleAvatar(
                      radius: 4.5,
                      backgroundColor: AppColors.amber,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          TrustScoreCard(
            scorePercent: summary.trustScorePercent,
            verifiedItemsCount: summary.verifiedItemsCount,
            totalItemsCount: summary.totalItemsCount,
            weeklyDeltaPercent: summary.weeklyTrustDeltaPercent,
          ),
        ],
      ),
    );
  }
}

class _QuickScanBanner extends StatelessWidget {
  const _QuickScanBanner({
    required this.scansThisWeek,
    required this.onScanTap,
  });

  final int scansThisWeek;
  final VoidCallback onScanTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Is it Authentic?',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Scan any barcode or QR to check it in 2 seconds.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                StatusBadge(
                  icon: Icons.auto_awesome,
                  label: '$scansThisWeek scans this week',
                  backgroundColor: AppColors.mintSoft,
                  foregroundColor: AppColors.mintText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          InkWell(
            key: const Key('home_quick_scan_btn'),
            customBorder: const CircleBorder(),
            onTap: onScanTap,
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.stockBlueGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.34),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeedsAttentionRow extends StatelessWidget {
  const _NeedsAttentionRow({required this.alerts, required this.onAlertTap});

  final List<AttentionAlert> alerts;
  final ValueChanged<AttentionAlert> onAlertTap;

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: alerts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final alert = alerts[index];
          final isDanger = alert.severity == AttentionSeverity.expiryDanger;
          return InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => onAlertTap(alert),
            child: Container(
              width: 222,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: isDanger
                    ? AppColors.expiryAlertGradient
                    : AppColors.warningCardGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isDanger
                              ? Icons.schedule_rounded
                              : Icons.gpp_maybe_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        alert.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecentScansCard extends StatelessWidget {
  const _RecentScansCard({required this.scans, required this.onScanTap});

  final List<ScanRecord> scans;
  final ValueChanged<ScanRecord> onScanTap;

  @override
  Widget build(BuildContext context) {
    final visible = scans.take(3).toList();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderSoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: List.generate(visible.length, (index) {
          final scan = visible[index];
          return Column(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onScanTap(scan),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      VerdictIconBadge(verdict: scan.verdict),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              scan.productName,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              scan.subtitleSummary,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (index < visible.length - 1)
                const Divider(
                  height: 1,
                  indent: 74,
                  endIndent: 16,
                  color: AppColors.borderSoft,
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  const _SectionTitleRow({
    required this.title,
    required this.actionLabel,
    required this.onActionTap,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        TextButton(
          onPressed: onActionTap,
          child: Text(
            actionLabel,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const ShopSummary _fallbackSummary = ShopSummary(
  trustScorePercent: 95,
  verifiedItemsCount: 1186,
  totalItemsCount: 1248,
  weeklyTrustDeltaPercent: 4,
  scansThisWeek: 42,
  genuineThisWeek: 39,
  flaggedThisWeek: 3,
  weeklyBars: [],
  digitalStockUnits: 1248,
  totalProductsCount: 42,
  lowStockCount: 6,
  expiryAlertsCount: 18,
  expiringThisWeekCount: 6,
  expiredCount: 2,
  activeReportsCount: 2,
  newReportUpdatesCount: 1,
  stockSparkline: [0.2, 0.4, 0.6, 0.9],
);
