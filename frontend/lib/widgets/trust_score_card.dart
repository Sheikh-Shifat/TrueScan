import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';
import 'status_badge.dart';

/// Translucent "SHOP TRUST SCORE" card embedded inside the Home blue header.
class TrustScoreCard extends StatelessWidget {
  const TrustScoreCard({
    super.key,
    required this.scorePercent,
    required this.verifiedItemsCount,
    required this.totalItemsCount,
    required this.weeklyDeltaPercent,
  });

  final int scorePercent;
  final int verifiedItemsCount;
  final int totalItemsCount;
  final int weeklyDeltaPercent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            height: 82,
            child: CustomPaint(
              painter: _RingProgressPainter(
                progress: (scorePercent / 100).clamp(0.0, 1.0),
                activeColor: Colors.white,
                trackColor: Colors.white.withValues(alpha: 0.24),
                strokeWidth: 7.5,
              ),
              child: Center(
                child: Text(
                  '$scorePercent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SHOP TRUST SCORE',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatComma(verifiedItemsCount)} of '
                  '${_formatComma(totalItemsCount)} items verified genuine',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                StatusBadge(
                  label: '▲ $weeklyDeltaPercent% this week',
                  backgroundColor: AppColors.mintSurface,
                  foregroundColor: AppColors.mintText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  const _RingProgressPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(_RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}

String _formatComma(int value) {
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
