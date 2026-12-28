import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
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
