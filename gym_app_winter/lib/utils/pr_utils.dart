import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// The one place that decides what a personal record (PR) is.
///
/// A set is a PR when no earlier set was at least as good:
/// - weighted: no earlier set had the same or more weight for the same or
///   more reps (after 60 kg × 8, 50 × 7 is not a PR but 60 × 9 is);
/// - bodyweight: no earlier set had the same or more reps;
/// - timed: no earlier set lasted as long or longer.
///
/// "Earlier" includes earlier sets of the same workout, so repeating a record
/// is not a new one. The first set of an exercise is always a PR.
class PrTracker {
  PrTracker(this.variant);

  final LogSetCardVariant variant;

  /// Only the sets no other set matches or beats: all a new one must beat.
  final List<({double weight, int amount})> _best = [];

  bool get isEmpty => _best.isEmpty;

  ({double weight, int amount})? _score(double weight, int reps, int seconds) {
    final score = switch (variant) {
      LogSetCardVariant.weighted => (weight: weight, amount: weight > 0 ? reps : 0),
      LogSetCardVariant.bodyweight => (weight: 0.0, amount: reps),
      LogSetCardVariant.timed => (weight: 0.0, amount: seconds),
    };
    return score.amount > 0 ? score : null;
  }

  /// Records the set, in the order sets were done, and returns whether it was
  /// a PR at that moment. Empty sets are ignored.
  bool add({double weight = 0, int reps = 0, int seconds = 0}) {
    final score = _score(weight, reps, seconds);
    if (score == null) return false;
    if (_best.any((b) => b.weight >= score.weight && b.amount >= score.amount)) return false;
    _best.removeWhere((b) => b.weight <= score.weight && b.amount <= score.amount);
    _best.add(score);
    return true;
  }

  /// Sets logged as another type (the exercise's type was changed since) are
  /// not comparable and are ignored.
  bool addLog(ExerciseLog log) => loggedVariant(log, variant) == variant && add(
        weight: log.weight,
        reps: log.reps,
        // Pre-v11 timed sets kept seconds in `weight`.
        seconds: log.time ?? log.weight.toInt(),
      );

  /// What a set that beats all sets so far is: "Your heaviest yet, 2.5 kg
  /// more", "Your most reps at 70 kg". Ask before [add]ing it.
  String recordText({double weight = 0, int reps = 0, int seconds = 0}) {
    T top<T extends num>(T Function(({double weight, int amount})) of, T none) =>
        _best.map(of).fold(none, (m, v) => v > m ? v : m);
    switch (variant) {
      case LogSetCardVariant.timed:
        return 'Your longest yet, ${formatSecondsMore(seconds - top((b) => b.amount, 0))} more';
      case LogSetCardVariant.bodyweight:
        return 'Your most reps yet, ${reps - top((b) => b.amount, 0)} more';
      case LogSetCardVariant.weighted:
        final more = weight - top((b) => b.weight, 0.0);
        return more > 0 ? 'Your heaviest yet, ${formatWeight(more)} kg more' : 'Your most reps at ${formatWeight(weight)} kg';
    }
  }

  PrTracker copy() => PrTracker(variant).._best.addAll(_best);
}

/// Ids of the logs (all of one exercise, any order) that were a PR when done.
/// After a type change each type has its own records.
Set<int> prLogIds(List<ExerciseLogWithWorkout> logs, LogSetCardVariant variant) {
  final ordered = [...logs]..sort((a, b) {
      final byStart = a.workout.startTime.compareTo(b.workout.startTime);
      if (byStart != 0) return byStart;
      final byWorkout = a.workout.id.compareTo(b.workout.id);
      return byWorkout != 0 ? byWorkout : a.log.setNumber.compareTo(b.log.setNumber);
    });
  final trackers = <LogSetCardVariant, PrTracker>{};
  return {
    for (final l in ordered)
      if (trackers.putIfAbsent(loggedVariant(l.log, variant), () => PrTracker(loggedVariant(l.log, variant))).addLog(l.log))
        l.log.id,
  };
}

/// [prLogIds] without those of the first workout: nothing to beat there. Each
/// way of logging has its own first workout.
Set<int> recordLogIds(List<ExerciseLogWithWorkout> logs, LogSetCardVariant variant) {
  final first = <LogSetCardVariant, Workout>{};
  for (final l in logs) {
    final known = first[loggedVariant(l.log, variant)];
    if (known == null || l.workout.startTime.isBefore(known.startTime)) {
      first[loggedVariant(l.log, variant)] = l.workout;
    }
  }
  final records = prLogIds(logs, variant);
  return {
    for (final l in logs)
      if (records.contains(l.log.id) && l.workout.id != first[loggedVariant(l.log, variant)]!.id) l.log.id,
  };
}

/// The sets that were a record when done, without those of the first workout
/// of an exercise: that one has nothing to beat.
List<LogWithWorkoutAndExercise> recordSets(List<LogWithWorkoutAndExercise> logs) {
  final byExercise = <String, List<LogWithWorkoutAndExercise>>{};
  for (final l in logs) {
    byExercise.putIfAbsent(_exerciseKey(l), () => []).add(l);
  }
  final result = <LogWithWorkoutAndExercise>[];
  for (final ofExercise in byExercise.values) {
    final exercise = ofExercise.first.exercise;
    final variant = exerciseVariant(exercise, [for (final l in ofExercise) l.log]);
    final records = recordLogIds(
      [for (final l in ofExercise) ExerciseLogWithWorkout(log: l.log, workout: l.workout)],
      variant,
    );
    result.addAll(ofExercise.where((l) => records.contains(l.log.id)));
  }
  return result;
}

String _exerciseKey(LogWithWorkoutAndExercise l) => l.log.exerciseId ?? l.log.exerciseName;

/// How many records were set from [from] on, counted as in [recordCounts].
int recordsSince(List<LogWithWorkoutAndExercise> logs, DateTime from) => recordCounts([
      for (final l in recordSets(logs))
        if (!l.workout.startTime.isBefore(from)) l,
    ]).values.fold(0, (sum, n) => sum + n);

/// Records by workout id, from [recordSets]: each exercise counts once per
/// workout, and never in the first workout that has it.
Map<String, int> recordCounts(List<LogWithWorkoutAndExercise> records) {
  final exercises = <String, Set<String>>{};
  for (final l in records) {
    exercises.putIfAbsent(l.workout.id, () => {}).add(_exerciseKey(l));
  }
  return exercises.map((id, names) => MapEntry(id, names.length));
}
