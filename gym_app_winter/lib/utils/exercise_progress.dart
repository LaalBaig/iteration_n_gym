import 'dart:math';

import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show StatsPeriod, formatStatNumber;
import 'package:gym_app_winter/utils/volume_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// The maths of the exercise page, apart from its widgets so it can be tested.

/// The sets of one exercise in one workout.
class ExerciseSession {
  const ExerciseSession({required this.workout, required this.sets, required this.variant, required this.recordIds});

  final Workout workout;
  final List<ExerciseLog> sets;

  /// How these sets were logged, which can differ from the exercise today.
  final LogSetCardVariant variant;

  /// Of [sets], those that were a record (see `recordLogIds`).
  final Set<int> recordIds;

  DateTime get date => workout.startTime;
  String get line => formatSetsLine(sets, variant);
}

/// Newest first.
List<ExerciseSession> exerciseSessions(List<ExerciseLogWithWorkout> logs, LogSetCardVariant variant) {
  final records = recordLogIds(logs, variant);
  final byWorkout = <String, List<ExerciseLogWithWorkout>>{};
  for (final l in logs) {
    byWorkout.putIfAbsent(l.workout.id, () => []).add(l);
  }
  return [
    for (final items in byWorkout.values)
      ExerciseSession(
        workout: items.first.workout,
        sets: [for (final i in items) i.log]..sort((a, b) => a.setNumber.compareTo(b.setNumber)),
        variant: loggedVariant(items.first.log, variant),
        recordIds: {
          for (final i in items)
            if (records.contains(i.log.id)) i.log.id,
        },
      ),
  ]..sort((a, b) => b.date.compareTo(a.date));
}

/// "80 kg × 8", "9 reps", "1:05".
String formatSet(ExerciseLog set, LogSetCardVariant variant) => formatSetsLine([set], variant);

/// The best set there is: the heaviest, then the most reps; the most reps; or
/// the longest. The first time it was reached counts. Null without any.
({ExerciseLog set, DateTime date})? bestSet(List<ExerciseSession> sessions, LogSetCardVariant variant) {
  ({ExerciseLog set, DateTime date})? best;
  (double, int) score(ExerciseLog l) => switch (variant) {
        LogSetCardVariant.weighted => (l.weight, l.reps),
        LogSetCardVariant.bodyweight => (0, l.reps),
        LogSetCardVariant.timed => (0, loggedSeconds(l)),
      };
  for (final session in sessions.reversed) {
    if (session.variant != variant) continue;
    for (final set in session.sets) {
      final (weight, amount) = score(set);
      if (weight <= 0 && amount <= 0) continue;
      final (bestWeight, bestAmount) = best == null ? (-1.0, -1) : score(best.set);
      if (weight > bestWeight || (weight == bestWeight && amount > bestAmount)) best = (set: set, date: session.date);
    }
  }
  return best;
}

/// What the progress chart can show.
enum ProgressMeasure {
  heaviest('Heaviest set'),
  mostReps('Best set'),
  longest('Longest set'),
  volume('Volume'),
  totalReps('Total reps');

  const ProgressMeasure(this.label);
  final String label;

  /// The first is the one shown until another is chosen.
  static List<ProgressMeasure> of(LogSetCardVariant variant) => switch (variant) {
        LogSetCardVariant.weighted => const [heaviest, volume, totalReps],
        LogSetCardVariant.bodyweight => const [mostReps, totalReps, volume],
        LogSetCardVariant.timed => const [longest],
      };

  /// One set, so the highest point is "Your best".
  bool get isBestSet => this == heaviest || this == mostReps || this == longest;

  double valueOf(ExerciseSession session) {
    final sets = session.sets;
    return switch (this) {
      heaviest => sets.map((s) => s.weight).fold(0, max),
      mostReps => sets.map((s) => s.reps.toDouble()).fold(0, max),
      longest => sets.map((s) => loggedSeconds(s).toDouble()).fold(0, max),
      totalReps => sets.fold(0, (sum, s) => sum + s.reps),
      volume => sets.fold(
          0,
          (sum, s) => sum +
              calcSetVolume(
                weight: s.weight,
                reps: s.reps,
                trackingType: null,
                category: '',
                exerciseType: session.variant.name,
                bodyweightKg: session.workout.bodyweightKg,
              ),
        ),
    };
  }

  /// "80 kg", "9 reps", "1:05".
  String format(double value) => switch (this) {
        heaviest => '${formatWeight(value)} kg',
        volume => '${formatStatNumber(value)} kg',
        mostReps || totalReps => '${value.toInt()} ${value == 1 ? 'rep' : 'reps'}',
        longest => formatClock(value.toInt()),
      };

  String _formatDifference(double value) => this == longest ? formatSecondsMore(value.toInt()) : format(value);
}

class ExerciseProgress {
  const ExerciseProgress({
    required this.points,
    required this.from,
    required this.comparison,
    required this.isBetter,
  });

  /// Oldest first.
  final List<({DateTime date, double value})> points;

  /// Where the time axis starts; it ends now.
  final DateTime from;
  final String comparison;
  final bool isBetter;

  /// The first highest point.
  int get best => points.isEmpty ? -1 : points.indexWhere((p) => p.value == highest);
  double get highest => points.map((p) => p.value).fold(0, max);
  double get lowest => points.map((p) => p.value).fold(highest, min);
}

/// [measure] over [period], compared with the same length of time before, or
/// with the first day when there is nothing before.
ExerciseProgress exerciseProgress(
  List<ExerciseSession> sessions,
  ProgressMeasure measure,
  StatsPeriod period,
  DateTime now,
) {
  final start = period.startFrom(now);
  final before = period.before(now);
  final all = [for (final s in sessions.reversed) (date: s.date, value: measure.valueOf(s))];
  final points = [
    for (final p in all)
      if (start == null || !p.date.isBefore(start)) p,
  ];
  if (points.isEmpty) {
    return ExerciseProgress(points: points, from: start ?? now, comparison: 'No sets in this period', isBetter: false);
  }
  final previous = [
    for (final p in all)
      if (before != null && !p.date.isBefore(before.from) && p.date.isBefore(before.to)) p.value,
  ];
  final highest = points.map((p) => p.value).reduce(max);
  final difference = highest - (previous.isEmpty ? points.first.value : previous.reduce(max));
  final than = previous.isEmpty ? 'on your first day' : 'the ${period.label} before';
  final amount = measure._formatDifference(difference.abs());
  return ExerciseProgress(
    points: points,
    // Without anything older, no long empty stretch in front of the line.
    from: start == null || all.first.date.isAfter(start) ? points.first.date : start,
    comparison: difference == 0
        ? (previous.isEmpty ? 'No change yet' : 'The same as $than')
        : '$amount ${difference > 0 ? 'more' : 'less'} than $than',
    isBetter: difference > 0,
  );
}
