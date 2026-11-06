import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/constants/spacing.dart';
import 'package:gym_app_winter/widgets/insight_card.dart';

/// Lifts ranked by kg volume for the selected period. Timed work is
/// excluded (seconds aren't kilograms; the summary shows it instead).
class TopExercisesCard extends StatelessWidget {
  final List<RankedExercise> ranked;
  final String periodLabel;

  const TopExercisesCard({super.key, required this.ranked, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    final brandPurple = Theme.of(context).colorScheme.primary;
    final maxVol = ranked.isEmpty ? 1.0 : ranked.first.volumeKg;

    return InsightCard(
      title: 'Top Exercises',
      icon: Icons.bar_chart_rounded,
      subtitle: 'By volume lifted · $periodLabel',
      child: ranked.isEmpty
          ? const StatsEmptyState(message: 'No weighted sets in this period')
          : Column(
              children: [
                for (var i = 0; i < ranked.length; i++)
                  _RankedBarRow(
                    rank: i + 1,
                    label: ranked[i].name,
                    sublabel: ranked[i].sets == 1 ? '1 set' : '${ranked[i].sets} sets',
                    fraction: (ranked[i].volumeKg / maxVol).clamp(0.04, 1.0),
                    value: '${formatStatNumber(ranked[i].volumeKg)} kg',
                    accentColor: brandPurple,
                  ),
              ],
            ),
    );
  }
}

// ── Internal ranked bar row ───────────────────────────────────────────────────

class _RankedBarRow extends StatelessWidget {
  final int rank;
  final String label;
  final String sublabel;
  final double fraction;
  final String value;
  final Color accentColor;

  const _RankedBarRow({
    required this.rank,
    required this.label,
    required this.sublabel,
    required this.fraction,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isTop = rank == 1;

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: ResponsiveHelper.w(28),
            height: ResponsiveHelper.w(28),
            decoration: BoxDecoration(
              color: isTop
                  ? accentColor.withValues(alpha: 0.15)
                  : colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(12),
                  fontWeight: FontWeight.bold,
                  color: isTop ? accentColor : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          // Label + progress bar
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: ResponsiveHelper.sp(13),
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(13),
                        fontWeight: FontWeight.bold,
                        color: isTop ? accentColor : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(ResponsiveHelper.w(4)),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      accentColor.withValues(alpha: isTop ? 0.9 : 0.55),
                    ),
                  ),
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  sublabel,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(11),
                    color: colorScheme.onSurfaceVariant,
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
