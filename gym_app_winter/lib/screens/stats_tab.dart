import 'package:flutter/material.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';

import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/widgets/muscle_volume_heatmap.dart';
import 'package:gym_app_winter/widgets/volume_trend_card.dart';
import 'package:gym_app_winter/widgets/workout_summary_card.dart';
import 'package:gym_app_winter/widgets/top_exercises_card.dart';
import 'package:gym_app_winter/widgets/muscle_group_focus_card.dart';
import 'package:gym_app_winter/widgets/personal_records_card.dart';

class StatsTab extends StatefulWidget {
  const StatsTab({super.key});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  late final Stream<List<LogWithWorkoutAndExercise>> _stream =
      DatabaseService().db.watchAllLogsWithWorkoutAndExercise();
  StatsPeriod _period = StatsPeriod.week;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return StreamBuilder<List<LogWithWorkoutAndExercise>>(
      stream: _stream,
      builder: (context, snapshot) {
        final logs = snapshot.data ?? [];
        return ValueListenableBuilder<double?>(
          // Rebuild when bodyweight changes in Profile: this tab stays mounted.
          valueListenable: Bodyweight.kg,
          builder: (context, bodyweightKg, _) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(ResponsiveHelper.w(24.0)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Stats',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 32,
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(16)),
                  if (snapshot.connectionState == ConnectionState.waiting && logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (logs.isEmpty)
                    _buildNoData(colorScheme)
                  else ...[
                    _buildPeriodChips(colorScheme),
                    SizedBox(height: ResponsiveHelper.h(20)),
                    ..._buildCards(logs, bodyweightKg),
                  ],
                  SizedBox(height: ResponsiveHelper.h(120)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildCards(List<LogWithWorkoutAndExercise> allLogs, double? bodyweightKg) {
    final now = DateTime.now();
    final logs = logsInPeriod(allLogs, _period, now);
    final buckets = PeriodBuckets.forPeriod(_period, now, earliest: earliestLog(allLogs));
    final heatmap = categoryHeatmap(logs, buckets);
    final label = _period.label;
    final gap = SizedBox(height: ResponsiveHelper.h(24));

    return [
      WorkoutSummaryCard(summary: summarize(logs, bodyweightKg), periodLabel: label),
      gap,
      VolumeTrendCard(labels: buckets.labels, values: volumeTrend(logs, buckets, bodyweightKg), periodLabel: label),
      gap,
      TopExercisesCard(ranked: topExercisesByVolume(logs, bodyweightKg), periodLabel: label),
      gap,
      MuscleGroupFocusCard(categories: setsByCategory(logs), periodLabel: label),
      gap,
      MuscleVolumeHeatmap(rows: heatmap.rows, cells: heatmap.cells, columnLabels: buckets.labels, periodLabel: label),
      gap,
      // Records are all-time by nature; they ignore the period.
      PersonalRecordsCard(records: personalRecords(allLogs)),
    ];
  }

  Widget _buildPeriodChips(ColorScheme colorScheme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final period in StatsPeriod.values)
            Padding(
              padding: EdgeInsets.only(right: ResponsiveHelper.w(8)),
              child: ChoiceChip(
                label: Text(period.label),
                selected: _period == period,
                showCheckmark: false,
                onSelected: (_) => setState(() => _period = period),
                labelStyle: TextStyle(
                  fontSize: ResponsiveHelper.sp(14),
                  fontWeight: FontWeight.w600,
                  color: _period == period ? colorScheme.onPrimary : colorScheme.onSurface,
                ),
                selectedColor: colorScheme.primary,
                backgroundColor: colorScheme.surfaceContainerHighest,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNoData(ColorScheme colorScheme) {
    return Padding(
      padding: EdgeInsets.only(top: ResponsiveHelper.h(64)),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.insights_rounded, color: colorScheme.onSurfaceVariant, size: ResponsiveHelper.w(40)),
            ),
            SizedBox(height: ResponsiveHelper.h(16)),
            Text(
              'No stats yet',
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(18),
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            SizedBox(height: ResponsiveHelper.h(8)),
            Text(
              'Finish a workout and your numbers show up here',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: ResponsiveHelper.sp(14), color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
