import 'package:flutter/material.dart' show DateUtils;
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show liftVolumeKg;
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// What History and the page of one past workout show, apart from their
/// widgets so it can be tested.

/// One exercise in one past workout.
typedef PastExercise = ({String name, List<ExerciseLog> logs, LogSetCardVariant variant});

class PastWorkout {
  const PastWorkout({
    required this.workout,
    required this.exercises,
    required this.records,
    required this.recordIds,
    required this.volumeKg,
  });

  final Workout workout;

  /// In the order they were logged.
  final List<PastExercise> exercises;

  /// How many exercises had a record.
  final int records;

  /// The sets that were one.
  final Set<int> recordIds;
  final double volumeKg;

  DateTime get start => workout.startTime;
  int get sets => exercises.fold(0, (sum, e) => sum + e.logs.length);
  String get description => workout.description?.trim() ?? '';

  /// Null for sets logged outside a workout.
  Duration? get length => workout.isStandalone ? null : (workout.endTime ?? start).difference(start);

  /// "Bench Press, Dips", "Bench Press, Overhead Press and 3 more".
  String get title {
    final names = [for (final e in exercises) e.name];
    if (names.isEmpty) return 'No sets logged';
    return names.length > 3 ? '${names.take(2).join(', ')} and\u00a0${names.length - 2}\u00a0more' : names.join(', ');
  }
}

/// [workouts] with what follows from all sets ever logged, [logs].
List<PastWorkout> pastWorkouts(List<WorkoutWithLogs> workouts, List<LogWithWorkoutAndExercise> logs) {
  final byLog = {for (final l in logs) l.log.id: l};
  final records = recordSets(logs);
  final counts = recordCounts(records);
  final recordIds = {for (final l in records) l.log.id};
  return [
    for (final item in workouts)
      PastWorkout(
        workout: item.workout,
        exercises: [
          for (final MapEntry(key: name, value: sets) in item.logsByExercise.entries)
            (name: name, logs: sets, variant: _variant(sets, byLog[sets.first.id])),
        ],
        records: counts[item.workout.id] ?? 0,
        recordIds: {for (final l in item.logs) if (recordIds.contains(l.id)) l.id},
        volumeKg: item.logs.fold(0, (sum, l) => sum + (byLog[l.id] == null ? 0 : liftVolumeKg(byLog[l.id]!))),
      ),
  ];
}

LogSetCardVariant _variant(List<ExerciseLog> sets, LogWithWorkoutAndExercise? known) =>
    loggedVariant(sets.first, known == null ? variantFromLogs(sets) : exerciseVariant(known.exercise, sets));

/// A workout that a search found, with the exercises that match by name. None
/// when it was found by its description, or by several exercises together.
typedef HistoryHit = ({PastWorkout workout, List<PastExercise> exercises});

/// Every word of [query] must be in an exercise name or the description.
List<HistoryHit> searchHistory(List<PastWorkout> workouts, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  bool matches(String text) => words.every(text.toLowerCase().contains);
  return [
    for (final w in workouts)
      if (matches([for (final e in w.exercises) e.name, w.description].join('\n')))
        (workout: w, exercises: words.isEmpty ? const [] : [for (final e in w.exercises) if (matches(e.name)) e]),
  ];
}

/// [hits] by month, in the order they have.
List<({DateTime month, List<HistoryHit> hits})> byMonth(List<HistoryHit> hits) {
  final months = <DateTime, List<HistoryHit>>{};
  for (final hit in hits) {
    months.putIfAbsent(DateTime(hit.workout.start.year, hit.workout.start.month), () => []).add(hit);
  }
  return [for (final MapEntry(:key, :value) in months.entries) (month: key, hits: value)];
}

/// The workouts of each day, in the order of the day.
Map<DateTime, List<PastWorkout>> byDay(List<PastWorkout> workouts) {
  final days = <DateTime, List<PastWorkout>>{};
  for (final w in workouts.reversed) {
    days.putIfAbsent(DateUtils.dateOnly(w.start), () => []).add(w);
  }
  return days;
}
