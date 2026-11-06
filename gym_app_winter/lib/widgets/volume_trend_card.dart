import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/insight_card.dart';

/// Lifting volume (kg) per column of the selected period: days of the week,
/// weeks of the month, months of the year, or years.
class VolumeTrendCard extends StatelessWidget {
  final List<String> labels;
  final List<double> values;
  final String periodLabel;

  const VolumeTrendCard({
    super.key,
    required this.labels,
    required this.values,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final peak = values.fold<double>(0, (a, b) => b > a ? b : a);

    return InsightCard(
      title: 'Volume Trend',
      icon: Icons.trending_up,
      subtitle: 'kg lifted · $periodLabel',
      child: peak == 0
          ? const StatsEmptyState(message: 'No weighted sets in this period')
          : SizedBox(
              height: ResponsiveHelper.h(140),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: _Bar(
                        label: labels[i],
                        value: values[i],
                        heightFactor: values[i] / peak,
                        isPeak: values[i] == peak,
                        color: colorScheme.primary,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.value,
    required this.heightFactor,
    required this.isPeak,
    required this.color,
  });

  final String label;
  final double value;
  final double heightFactor;
  final bool isPeak;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final empty = value == 0;
    final compact = value >= 1000 ? '${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}k' : value.toStringAsFixed(0);

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Leave room above the bar for its value label.
              final maxBar = constraints.maxHeight - ResponsiveHelper.h(18);
              final barHeight = empty ? 3.0 : (maxBar * heightFactor).clamp(4.0, maxBar);
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!empty)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        compact,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: ResponsiveHelper.sp(10),
                          fontWeight: isPeak ? FontWeight.bold : FontWeight.w500,
                          color: isPeak ? color : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  SizedBox(height: ResponsiveHelper.h(4)),
                  Tooltip(
                    triggerMode: TooltipTriggerMode.tap,
                    message: '$label: ${formatStatNumber(value)} kg',
                    child: Container(
                      width: ResponsiveHelper.w(16),
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: empty
                            ? colorScheme.surfaceContainerHighest
                            : color.withValues(alpha: isPeak ? 0.95 : 0.6),
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(4)),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        SizedBox(height: ResponsiveHelper.h(8)),
        Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(11),
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
