import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/constants/spacing.dart';
import 'package:gym_app_winter/widgets/insight_card.dart';

/// The 5 heaviest single lifts (all time, whatever period is selected).
/// The #1 entry is highlighted with a trophy icon and accent colouring.
class PersonalRecordsCard extends StatelessWidget {
  final List<PersonalRecord> records;

  const PersonalRecordsCard({super.key, required this.records});

  @override
  Widget build(BuildContext context) {
    final brandPurple = Theme.of(context).colorScheme.primary;

    return InsightCard(
      title: 'Personal Records',
      icon: Icons.emoji_events_rounded,
      subtitle: 'Heaviest set per exercise · All time',
      child: records.isEmpty
          ? const StatsEmptyState(message: 'Log weighted exercises to see PRs')
          : Column(
              children: [
                for (var i = 0; i < records.length; i++)
                  _PRRow(
                    rank: i + 1,
                    exerciseName: records[i].name,
                    category: records[i].category,
                    weight: records[i].weightKg,
                    accentColor: brandPurple,
                  ),
              ],
            ),
    );
  }
}

// ── Internal PR row ───────────────────────────────────────────────────────────

class _PRRow extends StatelessWidget {
  final int rank;
  final String exerciseName;
  final String category;
  final double weight;
  final Color accentColor;

  const _PRRow({
    required this.rank,
    required this.exerciseName,
    required this.category,
    required this.weight,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isTop = rank == 1;

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isTop
              ? accentColor.withValues(alpha: 0.07)
              : colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
          border: Border.all(
            color: isTop
                ? accentColor.withValues(alpha: 0.3)
                : colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            // Trophy for #1, rank label otherwise
            if (isTop)
              Icon(
                Icons.emoji_events_rounded,
                color: accentColor,
                size: ResponsiveHelper.w(22),
              )
            else
              SizedBox(
                width: ResponsiveHelper.w(22),
                child: Text(
                  '#$rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(12),
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            SizedBox(width: AppSpacing.sm),
            // Exercise name + category
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exerciseName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(13),
                      fontWeight: FontWeight.w600,
                      color: isTop ? accentColor : colorScheme.onSurface,
                    ),
                  ),
                  if (category.isNotEmpty)
                    Text(
                      category,
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(11),
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            // Weight chip
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: isTop
                    ? accentColor.withValues(alpha: 0.15)
                    : colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(8)),
              ),
              child: Text(
                '${formatWeight(weight)} kg',
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(13),
                  fontWeight: FontWeight.bold,
                  color: isTop ? accentColor : colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
