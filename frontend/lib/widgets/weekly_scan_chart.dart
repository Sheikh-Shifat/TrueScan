import 'package:material_ui/material_ui.dart';
import '../core/theme/app_colors.dart';
import '../models/shop_summary.dart';

/// Weekly bar chart matching the Figma "Scans this week" card.
class WeeklyScanChart extends StatelessWidget {
  const WeeklyScanChart({
    super.key,
    required this.genuineTotal,
    required this.flaggedTotal,
    required this.days,
  });

  final int genuineTotal;
  final int flaggedTotal;
  final List<DayScanStat> days;

  @override
  Widget build(BuildContext context) {
    final maxTotal = days.fold<int>(
      1,
      (best, item) => item.totalCount > best ? item.totalCount : best,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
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
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Scans this week',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$genuineTotal genuine · $flaggedTotal flagged',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const _LegendDot(color: AppColors.primaryDark, label: 'Genuine'),
              const SizedBox(width: 12),
              const _LegendDot(color: AppColors.amber, label: 'Flagged'),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 138,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((day) {
                final fraction = (day.genuineCount / maxTotal).clamp(0.18, 1.0);
                final barHeight = 96 * fraction;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (day.flaggedCount > 0) ...[
                        Container(
                          width: 28,
                          height: 7,
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Container(
                        width: 28,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: day.isHighlighted
                              ? AppColors.primaryDark
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        day.dayLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: day.isHighlighted
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: day.isHighlighted
                              ? AppColors.primaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
