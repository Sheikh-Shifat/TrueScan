import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';
import '../widgets/scan_viewfinder.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/status_badge.dart';

/// Authenticate / Scan screen matching the TrueScan Figma layout.
class AuthenticateScreen extends StatefulWidget {
  const AuthenticateScreen({
    super.key,
    required this.controller,
    this.liveCameraBuilder,
  });

  final AppController controller;
  final LiveCameraBuilder? liveCameraBuilder;

  @override
  State<AuthenticateScreen> createState() => _AuthenticateScreenState();
}

class _AuthenticateScreenState extends State<AuthenticateScreen> {
  final TextEditingController _manualCodeController = TextEditingController();
  bool _isCameraActive = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerUpdate);
  }

  @override
  void didUpdateWidget(covariant AuthenticateScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerUpdate);
      widget.controller.addListener(_handleControllerUpdate);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    _manualCodeController.dispose();
    super.dispose();
  }

  void _handleControllerUpdate() {
    // MainShellScreen uses an IndexedStack, so stop the camera automatically
    // whenever the user navigates away from the Authenticate tab.
    if (_isCameraActive && widget.controller.activeTabIndex != 1) {
      setState(() => _isCameraActive = false);
    }
  }

  Future<void> _runSampleScan(String code, ScanMode mode) async {
    if (_isCameraActive) {
      setState(() => _isCameraActive = false);
    }
    await widget.controller.verifyProductCode(code, mode: mode);
  }

  void _openCameraForMode(ScanMode mode) {
    widget.controller.setScanMode(mode);
    if (!_isCameraActive) {
      setState(() => _isCameraActive = true);
    }
  }

  void _closeCamera() {
    if (_isCameraActive) {
      setState(() => _isCameraActive = false);
    }
  }

  void _switchToManual() {
    widget.controller.setScanMode(ScanMode.manual);
    _closeCamera();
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
    setState(() => _isCameraActive = true);
  }

  Future<void> _handleLiveCodeDetected(
    String code,
    ScanMode detectedMode,
  ) async {
    if (mounted) {
      setState(() => _isCameraActive = false);
    }
    widget.controller.setScanMode(detectedMode);
    await widget.controller.verifyProductCode(code, mode: detectedMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Scanned ${detectedMode.label}: $code'),
        ),
      );
    }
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
          isCameraActive: _isCameraActive,
          scanMode: controller.scanMode,
          onOpenScanner: _handleOpenScanner,
          onCloseScanner: _closeCamera,
          onCodeDetected: _handleLiveCodeDetected,
          onSwitchToManual: _switchToManual,
          liveCameraBuilder: widget.liveCameraBuilder,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _ModeTile(
                key: const Key('scan_mode_barcode'),
                icon: Icons.qr_code_scanner_rounded,
                label: 'Barcode',
                selected: controller.scanMode == ScanMode.barcode,
                onTap: () => _openCameraForMode(ScanMode.barcode),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeTile(
                key: const Key('scan_mode_qr'),
                icon: Icons.qr_code_2_rounded,
                label: 'QR Code',
                selected: controller.scanMode == ScanMode.qrCode,
                onTap: () => _openCameraForMode(ScanMode.qrCode),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeTile(
                key: const Key('scan_mode_manual'),
                icon: Icons.keyboard_alt_outlined,
                label: 'Manual',
                selected: controller.scanMode == ScanMode.manual,
                onTap: _switchToManual,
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
            onScanAnother: () => _openCameraForMode(
              controller.scanMode == ScanMode.manual
                  ? ScanMode.qrCode
                  : controller.scanMode,
            ),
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
    super.key,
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
    required this.onScanAnother,
    this.onReport,
  });

  final ScanRecord record;
  final String? aiNote;
  final VoidCallback onScanAnother;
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
          _ResultRow(label: 'Mode', value: record.mode.label),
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
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('scan_another_button'),
              onPressed: onScanAnother,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan another'),
            ),
          ),
          if (record.verdict != ScanVerdict.genuine && onReport != null) ...[
            const SizedBox(height: 10),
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
