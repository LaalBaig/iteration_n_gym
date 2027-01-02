import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// One exercise of the finished workout.
typedef SummaryExercise = ({
  String name,

  /// "80 kg × 8, 7 · 82.5 kg × 6"
  String sets,

  /// Its best new record, or null.
  SummaryRecord? record,

  /// What was better than last time, or null. Not filled when there is a record.
  String? better,
});

/// [value] is the large number, [unit] what stands beside it.
typedef SummaryRecord = ({String value, String unit, String text});

/// The week of the workout: 7 days from Monday.
typedef SummaryWeek = ({List<bool> trained, int today, int days, int goal, int streak, String? title, String? text});

/// What the page after a workout tells, best news first. Only good news:
/// things that got worse or were missed are left out.
class WorkoutRecap {
  const WorkoutRecap({
    required this.title,
    required this.start,
    required this.length,
    required this.sets,
    required this.volumeKg,
    required this.exercises,
    required this.week,
  });

  final String title;
  final DateTime start;
  final Duration length;
  final int sets;
  final double volumeKg;
  final List<SummaryExercise> exercises;

  /// Null for a workout that was not this week.
  final SummaryWeek? week;

  Iterable<SummaryExercise> get records => exercises.where((e) => e.record != null);

  /// Null when [workoutId] is not in [logs] (any more).
  static WorkoutRecap? of(
    List<LogWithWorkoutAndExercise> logs,
    String workoutId,
    DateTime now, {
    int goal = defaultWeeklyGoal,
  }) {
    final own = [for (final l in logs) if (l.workout.id == workoutId) l];
    if (own.isEmpty) return null;
    final workout = own.first.workout;
    bool isEarlier(Workout w) {
      final byStart = w.startTime.compareTo(workout.startTime);
      return byStart < 0 || (byStart == 0 && w.id.compareTo(workout.id) < 0);
    }

    String keyOf(LogWithWorkoutAndExercise l) => l.log.exerciseId ?? l.log.exerciseName;
    final earlier = <String, List<LogWithWorkoutAndExercise>>{};
    for (final l in logs) {
      if (isEarlier(l.workout)) earlier.putIfAbsent(keyOf(l), () => []).add(l);
    }
    final byExercise = <String, List<LogWithWorkoutAndExercise>>{};
    for (final l in own) {
      byExercise.putIfAbsent(keyOf(l), () => []).add(l);
    }

    final exercises = <SummaryExercise>[
      for (final entry in byExercise.entries) _exercise(entry.value, earlier[entry.key] ?? const []),
    ];
    final records = exercises.where((e) => e.record != null).length;

    final days = {for (final l in logs) dayOf(l.workout.startTime)};
    final otherDays = {for (final l in logs) if (l.workout.id != workoutId) dayOf(l.workout.startTime)};
    final reachedNow = daysTrainedIn(days, workout.startTime) >= goal &&
        daysTrainedIn(otherDays, workout.startTime) < goal;
    final isThisWeek = weekStart(workout.startTime) == weekStart(now);

    return WorkoutRecap(
      title: switch (records) {
        1 => 'New record',
        > 1 => '$records new records',
        _ when reachedNow => 'Weekly goal reached',
        _ when otherDays.isEmpty => 'First workout done',
        _ => 'Workout done',
      },
      start: workout.startTime,
      length: (workout.endTime ?? workout.startTime).difference(workout.startTime),
      sets: own.length,
      volumeKg: own.fold(0, (sum, l) => sum + liftVolumeKg(l)),
      exercises: exercises,
      week: isThisWeek ? _week(days, workout.startTime, now, goal) : null,
    );
  }

  static SummaryExercise _exercise(
    List<LogWithWorkoutAndExercise> own,
    List<LogWithWorkoutAndExercise> earlier,
  ) {
    final exercise = own.first.exercise;
    final current = exercise.id.isEmpty
        ? variantFromLogs([for (final l in own) l.log])
        : variantFor(
            trackingType: exercise.trackingType,
            exerciseType: exercise.exerciseType,
            category: exercise.category,
          );
    final variant = loggedVariant(own.first.log, current);
    // Sets from before a change of type can't be compared.
    final comparable = [for (final l in earlier) if (loggedVariant(l.log, current) == variant) l];

    final before = PrTracker(variant);
    for (final l in comparable) {
      before.addLog(l.log);
    }
    ExerciseLog? best;
    if (!before.isEmpty) {
      final tracker = before.copy();
      for (final l in own) {
        if (!tracker.addLog(l.log)) continue;
        // The heaviest record is the one to tell; of the same weight, the
        // later one has more reps.
        if (best == null || variant != LogSetCardVariant.weighted || l.log.weight >= best.weight) best = l.log;
      }
    }
    return (
      name: own.first.log.exerciseName,
      sets: formatSetsLine([for (final l in own) l.log], variant),
      record: best == null ? null : _record(best, before),
      better: best == null ? _better(own, comparable, variant) : null,
    );
  }

  static SummaryRecord _record(ExerciseLog log, PrTracker before) {
    final seconds = loggedSeconds(log);
    final text = before.recordText(weight: log.weight, reps: log.reps, seconds: seconds);
    return switch (before.variant) {
      LogSetCardVariant.weighted => (value: formatWeight(log.weight), unit: 'kg × ${log.reps}', text: text),
      LogSetCardVariant.bodyweight => (value: '${log.reps}', unit: log.reps == 1 ? 'rep' : 'reps', text: text),
      LogSetCardVariant.timed => (value: formatClock(seconds), unit: '', text: text),
    };
  }

  /// Against the last workout with this exercise.
  static String? _better(
    List<LogWithWorkoutAndExercise> own,
    List<LogWithWorkoutAndExercise> earlier,
    LogSetCardVariant variant,
  ) {
    if (earlier.isEmpty) return null;
    final last = earlier
        .map((l) => l.workout)
        .reduce((a, b) => a.startTime.isAfter(b.startTime) || (a.startTime == b.startTime && a.id.compareTo(b.id) > 0) ? a : b);
    final before = [for (final l in earlier) if (l.workout.id == last.id) l.log];
    final now = [for (final l in own) l.log];
    num sum(List<ExerciseLog> logs, num Function(ExerciseLog) of) => logs.fold(0, (s, l) => s + of(l));
    double top(List<ExerciseLog> logs) => logs.fold(0, (m, l) => l.weight > m ? l.weight : m);

    if (variant == LogSetCardVariant.timed) {
      final more = (sum(now, loggedSeconds) - sum(before, loggedSeconds)).toInt();
      return more > 0 ? '${formatSecondsMore(more)} longer in total' : null;
    }
    if (variant == LogSetCardVariant.weighted) {
      final heavier = top(now) - top(before);
      if (heavier > 0) return '${formatWeight(heavier)} kg more on your heaviest set';
      // More reps at a lower weight is not better by itself.
      if (heavier < 0 || sum(now, (l) => l.weight * l.reps) <= sum(before, (l) => l.weight * l.reps)) return null;
    }
    final reps = (sum(now, (l) => l.reps) - sum(before, (l) => l.reps)).toInt();
    return reps > 0 ? '$reps more ${reps == 1 ? 'rep' : 'reps'} in total' : null;
  }

  static SummaryWeek _week(Set<DateTime> days, DateTime start, DateTime now, int goal) {
    final monday = weekStart(now);
    final trained = [
      for (var i = 0; i < 7; i++) days.contains(DateTime(monday.year, monday.month, monday.day + i)),
    ];
    final count = trained.where((t) => t).length;
    final streak = weekStreak(days, now, goal: goal);
    final missing = goal - count;
    final today = now.weekday - 1;
    final left = [for (var i = today; i < 7; i++) if (!trained[i]) i].length;

    final (String?, String?) told = missing <= 0
        ? (null, 'You reached your goal of $goal ${goal == 1 ? 'day' : 'days'}.')
        // Out of reach this week: only the days show, no bad news.
        : missing > left
            ? (null, null)
            : streak > 0
                ? (null, missing == 1
                    ? 'One more day this week makes it ${streak + 1}.'
                    : '$missing more days this week make it ${streak + 1}.')
                : ('Start a streak', count <= 1
                    ? 'Train $goal days in a week to start it.'
                    : missing == 1
                        ? 'One more day this week starts it.'
                        : '$missing more days this week start it.');
    return (
      trained: trained,
      today: weekStart(start) == monday ? start.weekday - 1 : today,
      days: count,
      goal: goal,
      // A streak that can't grow any more this week is left out.
      streak: told.$2 == null ? 0 : streak,
      title: told.$1,
      text: told.$2,
    );
  }
}
