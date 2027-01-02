import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_segments.dart';
import 'package:gym_app_winter/widgets/body_figure.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';
import 'package:gym_app_winter/widgets/start_workout_dock.dart';
import 'package:gym_app_winter/widgets/stats_exercises_card.dart';
import 'package:gym_app_winter/widgets/stats_muscles_card.dart';
import 'package:gym_app_winter/widgets/stats_volume_card.dart';

/// The third tab: volume, muscles and exercises for one rolling period.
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
  Widget build(BuildContext context) => StreamBuilder<List<LogWithWorkoutAndExercise>>(
        stream: _stream,
        builder: (context, snapshot) {
          // Nothing until the sets are known, so the empty state doesn't flash by.
          final logs = snapshot.data;
          final isNew = logs != null && logs.isEmpty;
          return Stack(
            children: [
              ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSize.margin,
                  8,
                  AppSize.margin,
                  // The tab bar, and above it the start button or the bar of a
                  // running workout.
                  MediaQuery.paddingOf(context).bottom + StartWorkoutDock.area + AppSize.section,
                ),
                children: [
                  Semantics(header: true, child: Text('Stats', style: AppText.pageTitle)),
                  const SizedBox(height: AppSize.margin),
                  if (isNew)
                    _buildNew(context)
                  else if (logs != null) ...[
                    AppSegments(
                      semanticLabel: 'Period',
                      options: {for (final p in StatsPeriod.values) p: p.label},
                      selected: _period,
                      onChanged: (p) => setState(() => _period = p),
                    ),
                    const SizedBox(height: AppSize.margin),
                    ..._buildCards(context, logs),
                  ],
                ],
              ),
              if (isNew)
                const StartWorkoutDock()
              else
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: MediaQuery.paddingOf(context).bottom,
                  child: const BottomFade(),
                ),
            ],
          );
        },
      );

  List<Widget> _buildCards(BuildContext context, List<LogWithWorkoutAndExercise> all) {
    final now = DateTime.now();
    final logs = logsInPeriod(all, _period, now);
    if (logs.isEmpty) return [_buildQuiet(context, all, now)];

    final earliest = earliestLog(all)!;
    final buckets = PeriodBuckets.forPeriod(_period, now, earliest: earliest);
    final summary = summarize(logs);
    final before = _period.before(now);
    return [
      StatsVolumeCard(
        key: ValueKey(_period), // a tapped bar belongs to one period
        range: formatPeriodRange(_period, now, earliest: earliest),
        summary: summary,
        comparison: before == null
            ? (text: 'Since ${DateFormat('MMMM y').format(earliest)}', more: false)
            : compareVolume(summary.volumeKg, summarize(logsBetween(all, before.from, before.to)).volumeKg, _period),
        buckets: buckets,
        values: volumeTrend(logs, buckets),
      ),
      const SizedBox(height: AppSize.margin),
      StatsMusclesCard(
        period: _period,
        muscles: setsByMuscle(logs),
        regions: setsByRegion(logs),
        buckets: buckets,
        overTime: muscleHeatmap(logs, buckets),
      ),
      const SizedBox(height: AppSize.margin),
      StatsExercisesCard(
        byVolume: topExercisesByVolume(logs),
        heaviest: heaviestSets(logs, recordIds: {for (final l in recordSets(all)) l.log.id}),
        showRecords: _period != StatsPeriod.all,
      ),
    ];
  }

  /// Nothing in this period, but there are older workouts.
  Widget _buildQuiet(BuildContext context, List<LogWithWorkoutAndExercise> all, DateTime now) {
    final last = all.map((l) => l.workout.startTime).reduce((a, b) => a.isAfter(b) ? a : b);
    final next = StatsPeriod.values
        .skip(_period.index + 1)
        .firstWhere((p) => logsInPeriod(all, p, now).isNotEmpty, orElse: () => StatsPeriod.all);
    // The year only where the same day could also be meant in this one.
    final day = DateFormat(now.difference(last).inDays < 300 ? 'EEE, MMM d' : 'EEE, MMM d, y').format(last);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No workouts in the last ${_period.label}', style: AppText.section),
          const SizedBox(height: 4),
          Text('Your last one was on $day.', style: AppText.secondary.copyWith(color: context.palette.secondary)),
          const SizedBox(height: AppSize.margin),
          AppButton(
            label: 'Show ${next == StatsPeriod.all ? 'all time' : next.label}',
            onTap: () => setState(() => _period = next),
          ),
        ],
      ),
    );
  }

  Widget _buildNew(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: AppSize.section),
        child: Column(
          children: [
            const BodyFigure(levels: {}, semanticLabel: 'Body, front and back. Nothing trained yet.'),
            const SizedBox(height: 20),
            Text('No stats yet', style: AppText.section),
            const SizedBox(height: 8),
            Text(
              'Finish a workout to see how much you lift, which muscles you train, and your heaviest sets.',
              textAlign: TextAlign.center,
              style: AppText.secondary.copyWith(color: context.palette.secondary),
            ),
          ],
        ),
      );
}
