import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';

/// Paints the upward area sparkline on the Digital Stock card.
class StockSparklinePainter extends CustomPainter {
  const StockSparklinePainter({required this.points});

  final List<double> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (points.length - 1);

    for (var i = 0; i < points.length; i++) {
      final x = i * stepX;
      final y = size.height - (points[i].clamp(0.05, 0.95) * size.height);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath
      ..lineTo(size.width, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.24),
          Colors.white.withValues(alpha: 0.03),
        ],
      ).createShader(Offset.zero & size);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    final lastY = size.height - (points.last.clamp(0.05, 0.95) * size.height);
    canvas.drawCircle(
      Offset(size.width, lastY),
      4.5,
      Paint()..color = AppColors.mintSurface,
    );
  }

  @override
  bool shouldRepaint(StockSparklinePainter oldDelegate) =>
      oldDelegate.points != points;
}

/// Paints the curved dashed "Factory -> your shop" route on Product Tracking.
class TrackingRoutePainter extends CustomPainter {
  const TrackingRoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p0 = Offset(14, size.height * 0.78);
    final p1 = Offset(size.width * 0.56, size.height * 0.34);
    final p2 = Offset(size.width - 14, size.height * 0.24);

    final curve = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * 0.20,
        p1.dx,
        p1.dy,
      )
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.50,
        p2.dx,
        p2.dy,
      );

    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (final metric in curve.computeMetrics()) {
      var distance = 0.0;
      const dashLen = 6.0;
      const gapLen = 5.5;
      while (distance < metric.length) {
        final next = math.min(distance + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance += dashLen + gapLen;
      }
    }

    final dotPaint = Paint()..color = Colors.white;
    canvas.drawCircle(p0, 6.5, dotPaint);
    canvas.drawCircle(p1, 5.5, Paint()..color = AppColors.mintSurface);
    canvas.drawCircle(p2, 8, dotPaint);
    canvas.drawCircle(p2, 3.5, Paint()..color = AppColors.teal);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Circular amber ring indicator for Expiry Alerts card.
class ExpiryRingPainter extends CustomPainter {
  const ExpiryRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.amberTint
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.05, 1.0),
      false,
      Paint()
        ..color = AppColors.amber
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(ExpiryRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
