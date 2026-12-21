import 'package:material_ui/material_ui.dart';
import '../controllers/app_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';
import '../services/network/api_client.dart';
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
    this.guest = false,
    this.liveCameraBuilder,
  });

  final AppController controller;
  final bool customerOnly;
  final bool guest;
  final LiveCameraBuilder? liveCameraBuilder;

  @override
  State<AuthenticateScreen> createState() => _AuthenticateScreenState();
}

class _AuthenticateScreenState extends State<AuthenticateScreen> {
  final TextEditingController _manualCodeController = TextEditingController();
  bool _isCameraActive = false;
  ScanMode _guestMode = ScanMode.qrCode;
  ScanRecord? _guestResult;
  String? _guestError;
  bool _guestScanning = false;

  bool get _customerOnly => widget.customerOnly || widget.guest;
  ScanMode get _mode => widget.guest ? _guestMode : widget.controller.scanMode;
  bool get _isScanning =>
      widget.guest ? _guestScanning : widget.controller.isScanning;

  @override
  void initState() {
    super.initState();
    if (widget.guest) {
      _isCameraActive = true;
      return;
    }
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
    if (!widget.guest && oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerUpdate);
      widget.controller.addListener(_handleControllerUpdate);
    }
  }

  @override
  void dispose() {
    if (!widget.guest) widget.controller.removeListener(_handleControllerUpdate);
    _manualCodeController.dispose();
    super.dispose();
  }

  void _setScanMode(ScanMode mode) {
    if (widget.guest) {
      setState(() {
        _guestMode = mode;
        _guestError = null;
      });
    } else {
      widget.controller.setScanMode(mode);
    }
  }

  Future<void> _verify(String code, ScanMode mode) async {
    if (!widget.guest) {
      await widget.controller.verifyProductCode(code, mode: mode);
      return;
    }
    if (_guestScanning) return;
    setState(() {
      _guestScanning = true;
      _guestResult = null;
      _guestError = null;
    });
    final result = await widget.controller.verifyGuestCode(code, mode);
    if (!mounted) return;
    setState(() {
      _guestScanning = false;
      _guestResult = result.dataOrNull;
      if (result case ApiFailure<ScanRecord>(:final error)) {
        _guestError = error.message;
      }
    });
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
    await _verify(code, ScanMode.manual);
  }

  void _openCameraForMode(ScanMode mode) {
    _setScanMode(mode);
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
    _setScanMode(ScanMode.manual);
    _closeCamera();
  }

  Future<void> _handleOpenScanner() async {
    final mode = _mode;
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
    if (!mounted || (widget.guest && (!_isCameraActive || _guestScanning))) return;
    setState(() => _isCameraActive = false);
    final mode = _customerOnly ? ScanMode.qrCode : detectedMode;
    _setScanMode(mode);
    await _verify(code, mode);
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
    if (!_customerOnly &&
        controller.recentScansState.isLoading &&
        controller.recentScansState.valueOrNull == null) {
      return const SingleChildScrollView(child: ScanSkeletonView());
    }

    final result = widget.guest ? _guestResult : controller.lastScanResult;
    final scanError = widget.guest ? _guestError : controller.scanError;
    final activeMode =
        _customerOnly && _mode == ScanMode.barcode
        ? ScanMode.qrCode
        : _mode;

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 16, 20, _customerOnly ? 32 : 114),
      children: [
        Text(
          _customerOnly ? 'Verify Product' : 'Authenticate',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _customerOnly
              ? 'Scan a QR code or enter a product code to verify authenticity.'
              : 'Scan a barcode, QR code, or enter a code to verify the product.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14.5),
        ),
        const SizedBox(height: 20),
        ScanViewfinder(
          isScanning: _isScanning,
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
            if (!_customerOnly) ...[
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
                label: _customerOnly ? 'QR Code Scan' : 'QR Code',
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
                onPressed: _isScanning ? null : _verifyTextCode,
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
            aiNote: widget.guest ? result.anomalyNote : controller.lastAiNote,
            onScanAnother: () => _openCameraForMode(
              _customerOnly
                  ? ScanMode.qrCode
                  : (activeMode == ScanMode.manual
                        ? ScanMode.qrCode
                        : activeMode),
            ),
            onReport: widget.guest || result.reported || !controller.hasActiveSession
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
        record.productDetails.containsKey('Demo data')
            ? 'Demo Registry Match'
            : 'Verified Authentic',
        AppColors.mintSoft,
        AppColors.mintText,
      ),
      ScanVerdict.suspicious => (
        record.reported ? 'Reported Counterfeit' : 'Counterfeit Alert',
        AppColors.redSoft,
        AppColors.red,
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
          _ResultRow(label: 'Method', value: record.mode.label),
          _ResultRow(label: 'Code', value: record.code),
          _ResultRow(label: 'Batch', value: record.batchCode),
          _ResultRow(
            label: 'Mfg / Exp',
            value: '${record.mfgDate} → ${record.expiryDate}',
          ),
          for (final detail in record.productDetails.entries)
            _ResultRow(label: detail.key, value: detail.value),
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
                aiNote!,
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
