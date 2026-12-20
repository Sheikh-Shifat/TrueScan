import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../core/theme/app_colors.dart';
import '../models/scan_record.dart';

/// Builder hook allowing widget tests to inject a deterministic scanner widget
/// without requiring physical camera hardware.
typedef LiveCameraBuilder =
    Widget Function({
      required ScanMode scanMode,
      required void Function(String code, ScanMode detectedMode) onDetected,
      required VoidCallback onClose,
      required VoidCallback onSwitchToManual,
    });

/// Whether the current platform supports live camera scanning via `mobile_scanner`.
bool get isLiveCameraSupported {
  if (kIsWeb) return true;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => true,
    _ => false,
  };
}

/// Interactive camera viewfinder card for QR code & barcode scanning.
class ScanViewfinder extends StatelessWidget {
  const ScanViewfinder({
    super.key,
    required this.onOpenScanner,
    required this.isScanning,
    this.isCameraActive = false,
    this.scanMode = ScanMode.barcode,
    this.onCloseScanner,
    this.onCodeDetected,
    this.onSwitchToManual,
    this.liveCameraBuilder,
  });

  final VoidCallback onOpenScanner;
  final bool isScanning;
  final bool isCameraActive;
  final ScanMode scanMode;
  final VoidCallback? onCloseScanner;
  final void Function(String code, ScanMode detectedMode)? onCodeDetected;
  final VoidCallback? onSwitchToManual;
  final LiveCameraBuilder? liveCameraBuilder;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isCameraActive ? 360 : 332,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF9E9D8B),
            Color(0xFFC2BE9C),
            Color(0xFF6B7B6B),
            Color(0xFF474E4A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: isCameraActive ? _buildLiveScanner() : _buildIdleViewfinder(),
    );
  }

  Widget _buildLiveScanner() {
    final handleDetected = onCodeDetected ?? (_, _) {};
    final handleClose = onCloseScanner ?? () {};
    final handleManual = onSwitchToManual ?? handleClose;

    if (liveCameraBuilder != null) {
      return liveCameraBuilder!(
        scanMode: scanMode,
        onDetected: handleDetected,
        onClose: handleClose,
        onSwitchToManual: handleManual,
      );
    }

    if (!isLiveCameraSupported) {
      return _UnsupportedCameraFallback(
        onClose: handleClose,
        onSwitchToManual: handleManual,
      );
    }

    return LiveCameraScannerPane(
      scanMode: scanMode,
      onCodeDetected: handleDetected,
      onCloseScanner: handleClose,
      onSwitchToManual: handleManual,
    );
  }

  Widget _buildIdleViewfinder() {
    final ctaLabel = switch ((isScanning, scanMode)) {
      (true, _) => 'Verifying pack...',
      (false, ScanMode.qrCode) => 'Open QR camera',
      (false, ScanMode.barcode) => 'Open barcode camera',
      (false, ScanMode.manual) => 'Verify manual code',
    };

    return Stack(
      children: [
        // Tap anywhere on the preview to launch the scanner directly
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isScanning ? null : onOpenScanner,
            child: const SizedBox.expand(),
          ),
        ),
        // Soft ambient glow simulating a blurred product pack behind lens
        Positioned(
          top: 48,
          left: 50,
          right: 50,
          child: IgnorePointer(
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFFE7E2BE).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(40),
              ),
            ),
          ),
        ),
        // Camera ready pill
        Positioned(
          top: 16,
          left: 16,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(radius: 4, backgroundColor: Color(0xFFEF4444)),
                  SizedBox(width: 7),
                  Text(
                    'Camera ready',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Center reticle brackets
        Center(
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 42),
              child: SizedBox(
                width: 96,
                height: 96,
                child: CustomPaint(
                  painter: const _ViewfinderBracketPainter(),
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Instruction & CTA button
        Positioned(
          left: 20,
          right: 20,
          bottom: 20,
          child: Column(
            children: [
              Text(
                scanMode == ScanMode.qrCode
                    ? 'Point camera at the QR code on the pack'
                    : 'Point camera at the barcode or QR on the pack',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  key: const Key('open_scanner_button'),
                  onPressed: isScanning ? null : onOpenScanner,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                    disabledBackgroundColor: Colors.white.withValues(
                      alpha: 0.85,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: isScanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(Icons.photo_camera_outlined, size: 20),
                  label: Text(
                    ctaLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Real-time camera QR & barcode scanner powered by `mobile_scanner`.
class LiveCameraScannerPane extends StatefulWidget {
  const LiveCameraScannerPane({
    super.key,
    required this.scanMode,
    required this.onCodeDetected,
    required this.onCloseScanner,
    required this.onSwitchToManual,
  });

  final ScanMode scanMode;
  final void Function(String code, ScanMode detectedMode) onCodeDetected;
  final VoidCallback onCloseScanner;
  final VoidCallback onSwitchToManual;

  @override
  State<LiveCameraScannerPane> createState() => _LiveCameraScannerPaneState();
}

class _LiveCameraScannerPaneState extends State<LiveCameraScannerPane>
    with SingleTickerProviderStateMixin {
  late MobileScannerController _scannerController;
  late final AnimationController _laserController;
  bool _hasHandledDetection = false;
  bool _torchEnabled = false;
  int _retryAttempt = 0;

  @override
  void initState() {
    super.initState();
    _scannerController = _createController();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  MobileScannerController _createController() {
    return MobileScannerController(
      autoStart: true,
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      formats: const <BarcodeFormat>[BarcodeFormat.all],
    );
  }

  @override
  void dispose() {
    _laserController.dispose();
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  void _handleDetect(BarcodeCapture capture) {
    if (_hasHandledDetection || !mounted) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;

      _hasHandledDetection = true;
      final detectedMode = barcode.format == BarcodeFormat.qrCode
          ? ScanMode.qrCode
          : ScanMode.barcode;
      unawaited(_scannerController.stop());
      widget.onCodeDetected(raw, detectedMode);
      return;
    }
  }

  Future<void> _handleToggleTorch() async {
    try {
      await _scannerController.toggleTorch();
      if (mounted) {
        setState(() => _torchEnabled = !_torchEnabled);
      }
    } catch (_) {
      // Desktop webcams and cameras without flash may not support torch.
    }
  }

  Future<void> _handleSwitchCamera() async {
    try {
      await _scannerController.switchCamera();
    } catch (_) {
      // Single-camera devices ignore flip requests gracefully.
    }
  }

  void _handleRetryCamera() {
    final oldController = _scannerController;
    setState(() {
      _hasHandledDetection = false;
      _torchEnabled = false;
      _retryAttempt++;
      _scannerController = _createController();
    });
    unawaited(oldController.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final modeTitle = widget.scanMode == ScanMode.qrCode
        ? 'Live · QR Scanner'
        : 'Live · Barcode Scanner';

    return Stack(
      key: const Key('live_camera_scanner_pane'),
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: const Color(0xFF0F172A),
          child: MobileScanner(
            key: ValueKey<int>(_retryAttempt),
            controller: _scannerController,
            fit: BoxFit.cover,
            onDetect: _handleDetect,
            placeholderBuilder: (context) => const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.6,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Requesting camera access...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            errorBuilder: (context, error) => _CameraErrorOverlay(
              error: error,
              onRetry: _handleRetryCamera,
              onSwitchToManual: widget.onSwitchToManual,
              onClose: widget.onCloseScanner,
            ),
          ),
        ),
        // Subtle gradient scrim for legible HUD overlays
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.42),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.58),
                  ],
                  stops: const [0.0, 0.25, 0.72, 1.0],
                ),
              ),
            ),
          ),
        ),
        // Top HUD: live status pill + camera controls
        Positioned(
          top: 14,
          left: 14,
          right: 14,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 4,
                      backgroundColor: Color(0xFF22C55E),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      modeTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _CameraHudButton(
                key: const Key('scanner_flip_camera_btn'),
                tooltip: 'Switch camera',
                icon: Icons.cameraswitch_outlined,
                onPressed: _handleSwitchCamera,
              ),
              const SizedBox(width: 8),
              _CameraHudButton(
                key: const Key('scanner_torch_btn'),
                tooltip: 'Toggle flash',
                icon: _torchEnabled
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                onPressed: _handleToggleTorch,
              ),
              const SizedBox(width: 8),
              _CameraHudButton(
                key: const Key('scanner_close_btn'),
                tooltip: 'Close camera',
                icon: Icons.close_rounded,
                onPressed: widget.onCloseScanner,
              ),
            ],
          ),
        ),
        // Center reticle with animated laser bar
        Center(
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: SizedBox(
                width: 176,
                height: 144,
                child: CustomPaint(
                  painter: const _ViewfinderBracketPainter(),
                  child: AnimatedBuilder(
                    animation: _laserController,
                    builder: (context, _) {
                      final dy = -52 + (_laserController.value * 104);
                      return Transform.translate(
                        offset: Offset(0, dy),
                        child: Center(
                          child: Container(
                            width: 136,
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: const Color(0xFF22C55E),
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF22C55E,
                                  ).withValues(alpha: 0.7),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        // Bottom instruction & Stop Camera CTA
        Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Align QR code or barcode inside the frame',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonalIcon(
                key: const Key('stop_scanner_button'),
                onPressed: widget.onCloseScanner,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.92),
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.stop_circle_outlined, size: 18),
                label: const Text(
                  'Stop',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CameraHudButton extends StatelessWidget {
  const _CameraHudButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.48),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        ),
      ),
    );
  }
}

class _CameraErrorOverlay extends StatelessWidget {
  const _CameraErrorOverlay({
    required this.error,
    required this.onRetry,
    required this.onSwitchToManual,
    required this.onClose,
  });

  final MobileScannerException error;
  final VoidCallback onRetry;
  final VoidCallback onSwitchToManual;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final (title, description) = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied => (
        'Camera permission blocked',
        'Allow camera access in your browser address bar or device settings, then tap Retry.',
      ),
      MobileScannerErrorCode.unsupported => (
        'Camera unavailable',
        'No compatible camera was detected on this browser or device.',
      ),
      _ => (
        'Could not start camera',
        error.errorDetails?.message ??
            'Make sure you are on HTTPS or localhost and no other app is using the camera.',
      ),
    };

    return Container(
      key: const Key('camera_error_overlay'),
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.fromLTRB(22, 56, 22, 22),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.videocam_off_outlined,
            color: Color(0xFFFBBF24),
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                key: const Key('camera_retry_button'),
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry camera'),
              ),
              OutlinedButton.icon(
                key: const Key('camera_manual_fallback_button'),
                onPressed: onSwitchToManual,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF64748B)),
                ),
                icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                label: const Text('Enter manually'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnsupportedCameraFallback extends StatelessWidget {
  const _UnsupportedCameraFallback({
    required this.onClose,
    required this.onSwitchToManual,
  });

  final VoidCallback onClose;
  final VoidCallback onSwitchToManual;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.camera_alt_outlined,
            color: Colors.white70,
            size: 40,
          ),
          const SizedBox(height: 12),
          const Text(
            'Live camera works on Web, Android, iOS & macOS',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Open TrueScan in Chrome or on mobile to scan QR codes and barcodes with your camera, or enter a code manually.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            children: [
              FilledButton(
                onPressed: onSwitchToManual,
                child: const Text('Enter manually'),
              ),
              OutlinedButton(
                onPressed: onClose,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Close'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ViewfinderBracketPainter extends CustomPainter {
  const _ViewfinderBracketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;

    const corner = 22.0;
    const radius = 12.0;

    // Top-left
    final tl = Path()
      ..moveTo(0, corner)
      ..lineTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..lineTo(corner, 0);
    canvas.drawPath(tl, paint);

    // Top-right
    final tr = Path()
      ..moveTo(size.width - corner, 0)
      ..lineTo(size.width - radius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, radius)
      ..lineTo(size.width, corner);
    canvas.drawPath(tr, paint);

    // Bottom-left
    final bl = Path()
      ..moveTo(0, size.height - corner)
      ..lineTo(0, size.height - radius)
      ..quadraticBezierTo(0, size.height, radius, size.height)
      ..lineTo(corner, size.height);
    canvas.drawPath(bl, paint);

    // Bottom-right
    final br = Path()
      ..moveTo(size.width - corner, size.height)
      ..lineTo(size.width - radius, size.height)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width,
        size.height - radius,
      )
      ..lineTo(size.width, size.height - corner);
    canvas.drawPath(br, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
