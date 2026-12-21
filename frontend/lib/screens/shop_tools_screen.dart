import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/product_item.dart';
import '../models/shop_summary.dart';
import '../services/supabase/supabase_inventory_repository.dart';
import '../widgets/chart_painters.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/status_badge.dart';

/// Shop Tools & Inventory screen matching the Figma "Others" tab.
class ShopToolsScreen extends StatelessWidget {
  const ShopToolsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summaryState.valueOrNull;
    final items = controller.inventoryState.valueOrNull ?? const [];

    if (controller.summaryState.isLoading && summary == null) {
      return const SingleChildScrollView(child: ShopToolsSkeletonView());
    }

    final resolvedSummary = summary ?? SupabaseInventoryRepository.emptySummary;

    return RefreshIndicator(
      onRefresh: () => controller.ensureTabLoaded(2, forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 114),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shop tools',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Stock, expiry, tracking & reports',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                key: const Key('shop_tools_search_btn'),
                borderRadius: BorderRadius.circular(18),
                onTap: () => _showInventorySheet(context, items),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderSoft),
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _DigitalStockHeroCard(
            summary: resolvedSummary,
            onTap: () => _showInventorySheet(context, items),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ExpiryAlertsCard(
                    summary: resolvedSummary,
                    onTap: () => _showInventorySheet(
                      context,
                      items
                          .where(
                            (item) =>
                                item.stockStatus == StockStatus.expiringSoon ||
                                item.stockStatus == StockStatus.expired,
                          )
                          .toList(),
                      title: 'Expiry alerts',
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _ProductTrackingCard(
                    onTap: () => _showTrackingSheet(context, items),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _FakeReportsBanner(
            activeCount: resolvedSummary.activeReportsCount,
            updatesCount: resolvedSummary.newReportUpdatesCount,
            onTap: () => _showReportsSheet(context),
          ),
          const SizedBox(height: 24),
          const Text(
            'Quick actions',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _QuickActionButton(
                key: const Key('quick_action_add_product'),
                icon: Icons.add_rounded,
                label: 'Add product',
                iconBg: AppColors.surfaceSoftBlue,
                iconColor: AppColors.primaryDark,
                onTap: () => _showAddProductSheet(context),
              ),
              _QuickActionButton(
                icon: Icons.qr_code_scanner_rounded,
                label: 'Scan to track',
                iconBg: AppColors.mintSoft,
                iconColor: AppColors.teal,
                onTap: () => controller.setTab(1),
              ),
              _QuickActionButton(
                icon: Icons.history_rounded,
                label: 'Stock history',
                iconBg: AppColors.amberSoft,
                iconColor: AppColors.amberDark,
                onTap: () => _showStockHistorySheet(context),
              ),
              _QuickActionButton(
                icon: Icons.description_outlined,
                label: 'Export',
                iconBg: AppColors.surfaceMuted,
                iconColor: AppColors.textPrimary,
                onTap: () => _showExportSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showInventorySheet(
    BuildContext context,
    List<ProductItem> items, {
    String title = 'Digital stock inventory',
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const Divider(color: AppColors.borderSoft),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${item.brand} · Batch ${item.batchCode}'
                        '${item.expiryDateLabel.trim().isEmpty ? '' : ' · Exp ${item.expiryDateLabel}'}'
                        '\n${item.expiryCountdown}',
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${item.quantity} units',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            item.stockStatus.name,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTrackingSheet(BuildContext context, List<ProductItem> items) {
    final tracked = items.firstWhere(
      (i) => i.trackingCheckpoints.isNotEmpty,
      orElse: () => items.first,
    );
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
            Text(
              'Supply trail · ${tracked.name}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            ...tracked.trackingCheckpoints.map(
              (cp) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.teal,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${cp.stage} · ${cp.location}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            cp.timestampLabel,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => const Padding(
        padding: EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fake product reports',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.redTint,
                child: Icon(Icons.flag_rounded, color: AppColors.red),
              ),
              title: Text(
                'Komol Beauty Cream 50g',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('New update · Manufacturer confirmed batch mismatch'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.amberTint,
                child: Icon(Icons.pending_outlined, color: AppColors.amberDark),
              ),
              title: Text(
                'Crunchy Time Biscuits',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Under distributor invoice verification'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddProductSheet(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    var name = '';
    var brand = '';
    var quantity = '20';
    var expiry = '';
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          20,
          22,
          24 + MediaQuery.viewInsetsOf(sheetCtx).bottom,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Add product to digital stock',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  onChanged: (value) => name = value.trim(),
                  decoration: const InputDecoration(
                    labelText: 'Product name',
                    hintText: 'e.g. Pran Mango Juice 250ml',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  onChanged: (value) => brand = value.trim(),
                  decoration: const InputDecoration(
                    labelText: 'Brand',
                    hintText: 'e.g. Pran Foods Ltd.',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: quantity,
                  onChanged: (value) => quantity = value.trim(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity (units)',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  onChanged: (value) => expiry = value.trim(),
                  validator: (value) {
                    final date = value?.trim() ?? '';
                    if (date.isEmpty || ProductItem.parseExpiryDate(date) != null) {
                      return null;
                    }
                    return 'Enter a valid expiry date.';
                  },
                  keyboardType: TextInputType.datetime,
                  decoration: const InputDecoration(
                    labelText: 'Expiry date (YYYY-MM-DD)',
                    hintText: 'Optional',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (saving ||
                        name.isEmpty ||
                        !formKey.currentState!.validate()) {
                      return;
                    }
                    saving = true;
                    final saved = await controller.addInventoryProduct(
                      name: name,
                      brand: brand.isEmpty ? 'Local FMCG' : brand,
                      category: 'Grocery',
                      barcode: '890${DateTime.now().millisecond}111',
                      quantity: int.tryParse(quantity) ?? 20,
                      expiryDateLabel: expiry,
                    );
                    saving = false;
                    if (!sheetCtx.mounted) return;
                    if (saved) {
                      Navigator.pop(sheetCtx);
                    } else {
                      ScaffoldMessenger.of(sheetCtx).showSnackBar(
                        const SnackBar(
                          content: Text('Could not save product.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Save Product'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showStockHistorySheet(BuildContext context) async {
    final history = await controller.fetchStockHistory();
    if (!context.mounted) return;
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
            const Text(
              'Stock history',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ...history.map(
              (entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  entry.productName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${entry.reason} · ${entry.timeLabel}'),
                trailing: Text(
                  entry.deltaLabel,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExportSheet(BuildContext context) async {
    final csv = await controller.exportInventoryCsv();
    if (!context.mounted) return;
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
            const Text(
              'Inventory CSV export preview',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                csv,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DigitalStockHeroCard extends StatelessWidget {
  const _DigitalStockHeroCard({required this.summary, required this.onTap});

  final ShopSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(26),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.stockBlueGradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.22),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: Colors.white,
                  ),
                ),
                StatusBadge(
                  label: '${summary.lowStockCount} low stock',
                  backgroundColor: AppColors.amber,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Digital stock',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatThousands(summary.digitalStockUnits),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'units · ${summary.totalProductsCount} products',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 142,
                  height: 54,
                  child: CustomPaint(
                    painter: StockSparklinePainter(
                      points: summary.stockSparkline,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiryAlertsCard extends StatelessWidget {
  const _ExpiryAlertsCard({required this.summary, required this.onTap});

  final ShopSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 174),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 68,
              height: 68,
              child: CustomPaint(
                painter: const ExpiryRingPainter(progress: 0.65),
                child: Center(
                  child: Text(
                    '${summary.expiryAlertsCount}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Expiry alerts',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${summary.expiringThisWeekCount} this week · ${summary.expiredCount} expired',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductTrackingCard extends StatelessWidget {
  const _ProductTrackingCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 174),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.trackingTealGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.teal.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(
              height: 64,
              width: double.infinity,
              child: CustomPaint(painter: TrackingRoutePainter()),
            ),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product tracking',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Factory → your shop',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FakeReportsBanner extends StatelessWidget {
  const _FakeReportsBanner({
    required this.activeCount,
    required this.updatesCount,
    required this.onTap,
  });

  final int activeCount;
  final int updatesCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFEF2F2), Color(0xFFFFFBEB)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.redTint),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.red,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.outlined_flag_rounded,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fake product reports',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$activeCount in progress · $updatesCount new update',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 13,
              backgroundColor: AppColors.red,
              child: Text(
                '$updatesCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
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
              child: Center(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatThousands(int value) {
  final str = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final reverseIdx = str.length - i;
    buffer.write(str[i]);
    if (reverseIdx > 1 && reverseIdx % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}
