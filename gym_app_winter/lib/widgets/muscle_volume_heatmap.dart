import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/insight_card.dart';

/// Sets per muscle per time column (see `muscleHeatmap`). Counting sets
/// keeps one unit across rows, so a cardio row and a lifting row compare
/// fairly.
class MuscleVolumeHeatmap extends StatelessWidget {
  final List<String> rows;
  final List<List<double>> cells;
  final List<String> columnLabels;
  final String periodLabel;

  const MuscleVolumeHeatmap({
    super.key,
    required this.rows,
    required this.cells,
    required this.columnLabels,
    required this.periodLabel,
  });

  Color getCellColor(double intensity, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (intensity == 0.0) {
      return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
    
    // 4 shades of brand purple representing volume intensity
    if (isDark) {
      if (intensity <= 0.25) return const Color(0xFF2E2452);
      if (intensity <= 0.50) return const Color(0xFF4C3BA5);
      if (intensity <= 0.75) return const Color(0xFF7562D5);
      return const Color(0xFF9F92EC);
    } else {
      if (intensity <= 0.25) return const Color(0xFFE8E5FA);
      if (intensity <= 0.50) return const Color(0xFFC6BFF4);
      if (intensity <= 0.75) return const Color(0xFF8B7CE6);
      return const Color(0xFF4C3BC9);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    var maxSets = 0.0;
    for (final row in cells) {
      for (final v in row) {
        if (v > maxSets) maxSets = v;
      }
    }

    const double cellSize = 28.0;
    const double cellPadding = 6.0;

    return InsightCard(
      title: 'Muscle Heatmap',
      icon: Icons.grid_on_rounded,
      subtitle: 'Sets per muscle · $periodLabel',
      child: rows.isEmpty ? const StatsEmptyState(message: 'Nothing logged in this period') : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pinned muscle labels
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: ResponsiveHelper.h(20)), // aligns with column headers
                  ...rows.map((cat) => SizedBox(
                        height: cellSize + cellPadding,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: ResponsiveHelper.sp(12),
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )),
                ],
              ),
              SizedBox(width: ResponsiveHelper.w(8)),
              // Horizontally scrollable grid
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: ResponsiveHelper.h(16),
                        child: Row(
                          children: [
                            for (final label in columnLabels)
                              SizedBox(
                                width: cellSize + cellPadding,
                                child: Center(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: ResponsiveHelper.sp(10),
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: ResponsiveHelper.h(4)),
                      for (var r = 0; r < rows.length; r++)
                        Row(
                          children: [
                            for (var c = 0; c < columnLabels.length; c++)
                              Padding(
                                padding: const EdgeInsets.all(cellPadding / 2),
                                child: Tooltip(
                                  triggerMode: TooltipTriggerMode.tap,
                                  preferBelow: false,
                                  message: '${rows[r]} · ${columnLabels[c]}: '
                                      '${formatSets(cells[r][c])}',
                                  child: Container(
                                    width: cellSize,
                                    height: cellSize,
                                    decoration: BoxDecoration(
                                      color: getCellColor(maxSets > 0 ? cells[r][c] / maxSets : 0.0, context),
                                      borderRadius: BorderRadius.circular(ResponsiveHelper.w(6)),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: ResponsiveHelper.h(16)),
          Text(
            'A set counts 1 for the main muscle and 0.5 for each other muscle.',
            style: TextStyle(fontSize: ResponsiveHelper.sp(11), color: colorScheme.onSurfaceVariant),
          ),
          SizedBox(height: ResponsiveHelper.h(8)),
          // Heatmap Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Less',
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(10),
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: ResponsiveHelper.w(6)),
              ...List.generate(5, (index) {
                final double intensity = index / 4.0;
                return Container(
                  width: 12,
                  height: 12,
                  margin: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(2)),
                  decoration: BoxDecoration(
                    color: getCellColor(intensity, context),
                    borderRadius: BorderRadius.circular(ResponsiveHelper.w(3)),
                  ),
                );
              }),
              SizedBox(width: ResponsiveHelper.w(6)),
              Text(
                'More',
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(10),
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
