import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';

/// Lightweight pulsing placeholder box used during progressive lazy tab loading.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 16,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 0.9).animate(_controller),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.border.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      ),
    );
  }
}

/// Skeleton layout for the Home Dashboard during initial lazy load.
class HomeSkeletonView extends StatelessWidget {
  const HomeSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 210, borderRadius: 28),
          SizedBox(height: 16),
          SkeletonBox(height: 132, borderRadius: 22),
          SizedBox(height: 20),
          SkeletonBox(width: 150, height: 22, borderRadius: 8),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: SkeletonBox(height: 108, borderRadius: 20)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(height: 108, borderRadius: 20)),
            ],
          ),
          SizedBox(height: 18),
          SkeletonBox(height: 190, borderRadius: 22),
        ],
      ),
    );
  }
}

/// Skeleton layout for Authenticate / Scan during lazy load.
class ScanSkeletonView extends StatelessWidget {
  const ScanSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 180, height: 30, borderRadius: 10),
          SizedBox(height: 8),
          SkeletonBox(width: 260, height: 18, borderRadius: 8),
          SizedBox(height: 20),
          SkeletonBox(height: 330, borderRadius: 28),
          SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: SkeletonBox(height: 88, borderRadius: 18)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 88, borderRadius: 18)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 88, borderRadius: 18)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton layout for Shop Tools during lazy load.
class ShopToolsSkeletonView extends StatelessWidget {
  const ShopToolsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 160, height: 30, borderRadius: 10),
          SizedBox(height: 18),
          SkeletonBox(height: 175, borderRadius: 24),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SkeletonBox(height: 165, borderRadius: 22)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(height: 165, borderRadius: 22)),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBox(height: 82, borderRadius: 20),
        ],
      ),
    );
  }
}

/// Skeleton layout for Profile during lazy load.
class ProfileSkeletonView extends StatelessWidget {
  const ProfileSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 310, borderRadius: 28),
          SizedBox(height: 20),
          SkeletonBox(width: 140, height: 22, borderRadius: 8),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: SkeletonBox(height: 126, borderRadius: 20)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 126, borderRadius: 20)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(height: 126, borderRadius: 20)),
            ],
          ),
          SizedBox(height: 16),
          SkeletonBox(height: 170, borderRadius: 22),
        ],
      ),
    );
  }
}
