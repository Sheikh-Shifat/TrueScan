import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';

/// Camera-ready mock scanner viewfinder card matching the Authenticate screen.
class ScanViewfinder extends StatelessWidget {
  const ScanViewfinder({
    super.key,
    required this.onOpenScanner,
    required this.isScanning,
  });

  final VoidCallback onOpenScanner;
  final bool isScanning;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 332,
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
      child: Stack(
        children: [
          // Soft ambient glow simulating a blurred product pack behind lens
          Positioned(
            top: 48,
            left: 50,
            right: 50,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFFE7E2BE).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(40),
              ),
            ),
          ),
          // Camera ready pill
          Positioned(
            top: 16,
            left: 16,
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
          // Center reticle brackets
          Center(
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
          // Instruction & CTA button
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Column(
              children: [
                const Text(
                  'Point at the barcode or QR on the pack',
                  textAlign: TextAlign.center,
                  style: TextStyle(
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
                      isScanning ? 'Verifying pack...' : 'Open scanner',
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
