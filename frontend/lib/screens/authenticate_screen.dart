import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';
import '../widgets/scan_viewfinder.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/status_badge.dart';

/// Product verification screen connected directly to live Supabase Postgres.
///
/// In [customerOnly] mode, Customers strictly see **QR Code Scan** and
/// **Text Code Verification** (zero mock/demo triggers).
class AuthenticateScreen extends StatefulWidget {
  const AuthenticateScreen({
    super.key,
    required this.controller,
    this.customerOnly = false,
    this.liveCameraBuilder,
  });

  final AppController controller;
  final bool customerOnly;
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
    if (widget.customerOnly && widget.controller.scanMode == ScanMode.barcode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.controller.setScanMode(ScanMode.qrCode);
        }
      });
    }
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
    // Stop camera automatically when switching away from the Scan tab in multi-tab shells.
    if (!widget.customerOnly &&
        _isCameraActive &&
        widget.controller.activeTabIndex != 1) {
      setState(() => _isCameraActive = false);
    }
  }

  Future<void> _verifyTextCode() async {
    final code = _manualCodeController.text.trim();
    if (code.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a product or QR code to verify.'),
          ),
        );
      }
      return;
    }
    if (_isCameraActive) {
      setState(() => _isCameraActive = false);
    }
    await widget.controller.verifyProductCode(code, mode: ScanMode.manual);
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
      await _verifyTextCode();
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
    final mode = widget.customerOnly ? ScanMode.qrCode : detectedMode;
    widget.controller.setScanMode(mode);
    await widget.controller.verifyProductCode(code, mode: mode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Scanned ${mode.label}: $code'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (!widget.customerOnly &&
        controller.recentScansState.isLoading &&
        controller.recentScansState.valueOrNull == null) {
      return const SingleChildScrollView(child: ScanSkeletonView());
    }

    final result = controller.lastScanResult;
    final scanError = controller.scanError;
    final activeMode =
        widget.customerOnly && controller.scanMode == ScanMode.barcode
        ? ScanMode.qrCode
        : controller.scanMode;

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, widget.customerOnly ? 32 : 114),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                widget.customerOnly ? 'Verify Product' : 'Authenticate',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.mintSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(radius: 3.5, backgroundColor: AppColors.teal),
                  SizedBox(width: 6),
                  Text(
                    'Supabase Live',
                    style: TextStyle(
                      color: AppColors.mintText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          widget.customerOnly
              ? 'Scan a QR code with your camera or enter a text code to verify real vs fake in real time.'
              : 'Asol or fake? Verify against the live Supabase Postgres product registry.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14.5),
        ),
        const SizedBox(height: 20),
        ScanViewfinder(
          isScanning: controller.isScanning,
          isCameraActive: _isCameraActive,
          scanMode: activeMode,
          onOpenScanner: _handleOpenScanner,
          onCloseScanner: _closeCamera,
          onCodeDetected: _handleLiveCodeDetected,
          onSwitchToManual: _switchToManual,
          liveCameraBuilder: widget.liveCameraBuilder,
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            if (!widget.customerOnly) ...[
              Expanded(
                child: _ModeTile(
                  key: const Key('scan_mode_barcode'),
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Barcode',
                  selected: activeMode == ScanMode.barcode,
                  onTap: () => _openCameraForMode(ScanMode.barcode),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: _ModeTile(
                key: const Key('scan_mode_qr'),
                icon: Icons.qr_code_2_rounded,
                label: widget.customerOnly ? 'QR Code Scan' : 'QR Code',
                selected: activeMode == ScanMode.qrCode,
                onTap: () => _openCameraForMode(ScanMode.qrCode),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ModeTile(
                key: const Key('scan_mode_manual'),
                icon: Icons.keyboard_alt_outlined,
                label: 'Text Code',
                selected: activeMode == ScanMode.manual,
                onTap: _switchToManual,
              ),
            ),
          ],
        ),
        if (activeMode == ScanMode.manual) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('manual_code_input'),
                  controller: _manualCodeController,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Enter product code (e.g. TS-REAL-1001)',
                    prefixIcon: Icon(Icons.tag_rounded),
                  ),
                  onSubmitted: (_) => _verifyTextCode(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                key: const Key('manual_verify_btn'),
                onPressed: controller.isScanning ? null : _verifyTextCode,
                child: const Text('Verify'),
              ),
            ],
          ),
        ],
        if (scanError != null) ...[
          const SizedBox(height: 16),
          Container(
            key: const Key('scan_error_banner'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.redSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.redTint),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.red,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    scanError,
                    style: const TextStyle(
                      color: AppColors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (result != null) ...[
          const SizedBox(height: 18),
          _VerificationResultCard(
            record: result,
            aiNote: controller.lastAiNote,
            onScanAnother: () => _openCameraForMode(
              widget.customerOnly
                  ? ScanMode.qrCode
                  : (activeMode == ScanMode.manual
                        ? ScanMode.qrCode
                        : activeMode),
            ),
            onReport: result.reported || !controller.hasActiveSession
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
              textAlign: TextAlign.center,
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
        'REAL · Verified Authentic',
        AppColors.mintSoft,
        AppColors.mintText,
      ),
      ScanVerdict.suspicious => (
        record.reported
            ? 'FAKE · Reported Counterfeit'
            : 'FAKE · Counterfeit Alert',
        AppColors.redSoft,
        AppColors.red,
      ),
      ScanVerdict.notRegistered => (
        'NOT FOUND · Unregistered Code',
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
          _ResultRow(label: 'Method', value: record.mode.label),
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
                color: badgeBg.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Verification Note: $aiNote',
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
              label: const Text('Scan another QR code'),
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
                label: const Text('Report Counterfeit Product'),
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
