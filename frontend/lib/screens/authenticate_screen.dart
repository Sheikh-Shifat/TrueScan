import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';
import '../widgets/scan_viewfinder.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/status_badge.dart';

/// Authenticate / Scan screen matching the TrueScan Figma layout.
class AuthenticateScreen extends StatefulWidget {
  const AuthenticateScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<AuthenticateScreen> createState() => _AuthenticateScreenState();
}

class _AuthenticateScreenState extends State<AuthenticateScreen> {
  final TextEditingController _manualCodeController = TextEditingController();

  @override
  void dispose() {
    _manualCodeController.dispose();
    super.dispose();
  }

  Future<void> _runSampleScan(String code, ScanMode mode) async {
    await widget.controller.verifyProductCode(code, mode: mode);
  }

  Future<void> _handleOpenScanner() async {
    final mode = widget.controller.scanMode;
    if (mode == ScanMode.manual) {
      final code = _manualCodeController.text.trim();
      await _runSampleScan(
        code.isEmpty ? '890123456001' : code,
        ScanMode.manual,
      );
      return;
    }
    await _runSampleScan('890123456001', mode);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller.recentScansState.isLoading &&
        controller.recentScansState.valueOrNull == null) {
      return const SingleChildScrollView(child: ScanSkeletonView());
    }

    final result = controller.lastScanResult;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 114),
      children: [
        const Text(
          'Authenticate',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Asol or fake? Find out before it reaches your shelf.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
        ),
        const SizedBox(height: 20),
        ScanViewfinder(
          isScanning: controller.isScanning,
          onOpenScanner: _handleOpenScanner,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _ModeTile(
                icon: Icons.qr_code_scanner_rounded,
                label: 'Barcode',
                selected: controller.scanMode == ScanMode.barcode,
                onTap: () => controller.setScanMode(ScanMode.barcode),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeTile(
                icon: Icons.qr_code_2_rounded,
                label: 'QR Code',
                selected: controller.scanMode == ScanMode.qrCode,
                onTap: () => controller.setScanMode(ScanMode.qrCode),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeTile(
                icon: Icons.keyboard_alt_outlined,
                label: 'Manual',
                selected: controller.scanMode == ScanMode.manual,
                onTap: () => controller.setScanMode(ScanMode.manual),
              ),
            ),
          ],
        ),
        if (controller.scanMode == ScanMode.manual) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('manual_code_input'),
                  controller: _manualCodeController,
                  decoration: const InputDecoration(
                    hintText: 'Enter barcode / batch (e.g. 890123456002)',
                    prefixIcon: Icon(Icons.tag_rounded),
                  ),
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      _runSampleScan(value.trim(), ScanMode.manual);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                key: const Key('manual_verify_btn'),
                onPressed: controller.isScanning
                    ? null
                    : () => _runSampleScan(
                        _manualCodeController.text.trim().isEmpty
                            ? '890123456001'
                            : _manualCodeController.text.trim(),
                        ScanMode.manual,
                      ),
                child: const Text('Check'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'Interactive mock scan triggers',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              key: const Key('mock_scan_genuine'),
              avatar: const Icon(
                Icons.verified_outlined,
                size: 17,
                color: AppColors.mintText,
              ),
              label: const Text('Verified Oil'),
              onPressed: () =>
                  _runSampleScan('890123456001', controller.scanMode),
            ),
            ActionChip(
              key: const Key('mock_scan_suspicious'),
              avatar: const Icon(
                Icons.warning_amber_rounded,
                size: 17,
                color: AppColors.amberDark,
              ),
              label: const Text('Suspicious Cream'),
              onPressed: () =>
                  _runSampleScan('890123456002', controller.scanMode),
            ),
            ActionChip(
              key: const Key('mock_scan_unregistered'),
              avatar: const Icon(
                Icons.help_outline_rounded,
                size: 17,
                color: AppColors.primaryDark,
              ),
              label: const Text('Unregistered Pack'),
              onPressed: () =>
                  _runSampleScan('999000111222', controller.scanMode),
            ),
          ],
        ),
        if (result != null) ...[
          const SizedBox(height: 18),
          _VerificationResultCard(
            record: result,
            aiNote: controller.lastAiNote,
            onReport: result.reported
                ? null
                : () async {
                    final ok = await controller.reportScan(result.id);
                    if (context.mounted && ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Reported ${result.productName} for counterfeit review.',
                          ),
                        ),
                      );
                    }
                  },
          ),
        ],
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.mintSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.teal : AppColors.borderSoft,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 24,
              color: selected ? AppColors.teal : AppColors.textPrimary,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.teal : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerificationResultCard extends StatelessWidget {
  const _VerificationResultCard({
    required this.record,
    required this.aiNote,
    this.onReport,
  });

  final ScanRecord record;
  final String? aiNote;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = switch (record.verdict) {
      ScanVerdict.genuine => (
        'Verified Genuine',
        AppColors.mintSoft,
        AppColors.mintText,
      ),
      ScanVerdict.suspicious => (
        record.reported ? 'Suspicious · Reported' : 'Suspicious Warning',
        AppColors.amberTint,
        AppColors.amberDark,
      ),
      ScanVerdict.notRegistered => (
        'Not Registered',
        AppColors.surfaceSoftBlue,
        AppColors.primaryDark,
      ),
    };

    return Container(
      key: const Key('scan_result_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: badgeFg.withValues(alpha: 0.35), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VerdictIconBadge(verdict: record.verdict),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(
                      label: badgeLabel,
                      backgroundColor: badgeBg,
                      foregroundColor: badgeFg,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      record.productName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      record.brand,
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
          const Divider(height: 24, color: AppColors.borderSoft),
          _ResultRow(label: 'Code', value: record.code),
          _ResultRow(label: 'Batch', value: record.batchCode),
          _ResultRow(
            label: 'Mfg / Exp',
            value: '${record.mfgDate} → ${record.expiryDate}',
          ),
          if (record.distributorName != null)
            _ResultRow(label: 'Distributor', value: record.distributorName!),
          if (aiNote != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: badgeBg.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'AI Anomaly Check: $aiNote',
                style: TextStyle(
                  color: badgeFg,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (record.verdict != ScanVerdict.genuine && onReport != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onReport,
                style: FilledButton.styleFrom(backgroundColor: AppColors.red),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Report Suspicious Product'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 88,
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
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
