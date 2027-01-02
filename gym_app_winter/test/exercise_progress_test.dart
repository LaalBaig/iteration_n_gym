import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/exercise_progress.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show StatsPeriod;
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

var _id = 0;

List<ExerciseLogWithWorkout> _session(
  DateTime at,
  List<(double, int)> sets, {
  List<int> times = const [],
  String? loggedAs,
  double? bodyweightKg,
}) {
  final workout = Workout(id: 'w${_id++}', startTime: at, isStandalone: false, bodyweightKg: bodyweightKg);
  return [
    for (final (i, (weight, reps)) in [...sets, for (final _ in times) (0.0, 0)].indexed)
      ExerciseLogWithWorkout(
        workout: workout,
        log: ExerciseLog(
          id: _id++,
          workoutId: workout.id,
          exerciseName: 'X',
          setNumber: i + 1,
          weight: weight,
          reps: reps,
          time: times.isEmpty ? null : times[i],
          loggedAs: loggedAs,
        ),
      ),
  ];
}

void main() {
  const weighted = LogSetCardVariant.weighted;
  final now = DateTime(2027, 1, 2, 12);

  test('sessions: newest first, sets in order, no record in the first', () {
    final sessions = exerciseSessions([
      ..._session(DateTime(2026, 12, 20), [(60, 8)]).reversed,
      ..._session(DateTime(2026, 12, 28), [(62.5, 8), (60, 8)]).reversed,
    ], weighted);
    expect([for (final s in sessions) s.line], ['62.5 kg × 8 · 60 kg × 8', '60 kg × 8']);
    expect([for (final s in sessions) s.recordIds.length], [1, 0]);
  });

  test('best: heaviest, then most reps, the first time it was reached', () {
    final sessions = exerciseSessions([
      ..._session(DateTime(2026, 12, 1), [(80, 6), (60, 20)]),
      ..._session(DateTime(2026, 12, 8), [(80, 8)]),
      ..._session(DateTime(2026, 12, 15), [(80, 8)]),
    ], weighted);
    final best = bestSet(sessions, weighted)!;
    expect((best.set.weight, best.set.reps, best.date), (80, 8, DateTime(2026, 12, 8)));
  });

  test('best leaves out sets logged as another type', () {
    final sessions = exerciseSessions(_session(DateTime(2026, 12, 1), [], times: [45], loggedAs: 'timed'), weighted);
    expect(sessions.single.variant, LogSetCardVariant.timed);
    expect(bestSet(sessions, weighted), isNull);
  });

  group('progress', () {
    final sessions = exerciseSessions([
      ..._session(DateTime(2025, 6, 1), [(50, 10)]),
      ..._session(DateTime(2026, 11, 20), [(70, 8)]),
      ..._session(DateTime(2026, 12, 20), [(72.5, 5)]),
      ..._session(DateTime(2026, 12, 28), [(70, 8), (70, 8)]),
    ], weighted);
    ExerciseProgress of(ProgressMeasure m, StatsPeriod p) => exerciseProgress(sessions, m, p, now);

    test('compares with the time before', () {
      final weeks = of(ProgressMeasure.heaviest, StatsPeriod.month);
      expect(weeks.comparison, '2.5 kg more than the 4 weeks before');
      expect((weeks.points.length, weeks.best, weeks.highest, weeks.lowest), (2, 0, 72.5, 70));
      expect(of(ProgressMeasure.heaviest, StatsPeriod.year).comparison, '22.5 kg more than the 12 months before');
      expect(of(ProgressMeasure.volume, StatsPeriod.month).comparison, '560 kg more than the 4 weeks before');
    });

    test('for all time, with the first day', () {
      final all = of(ProgressMeasure.totalReps, StatsPeriod.all);
      expect(all.comparison, '6 reps more than on your first day');
      expect(all.from, DateTime(2025, 6, 1));
    });

    test('a short history starts at its first day, not at an empty year', () {
      final short = exerciseProgress(sessions.take(2).toList(), ProgressMeasure.heaviest, StatsPeriod.year, now);
      expect(short.from, DateTime(2026, 12, 20));
      expect(short.comparison, 'No change yet');
    });

    test('nothing in the period', () {
      final none = exerciseProgress(sessions, ProgressMeasure.heaviest, StatsPeriod.month, DateTime(2027, 6));
      expect((none.points.isEmpty, none.comparison), (true, 'No sets in this period'));
    });

    test('bodyweight volume uses the weight of that day; times read as times', () {
      final body = exerciseSessions(_session(DateTime(2026, 12, 1), [(0, 10)], bodyweightKg: 80), LogSetCardVariant.bodyweight);
      expect(ProgressMeasure.volume.valueOf(body.single), 800);
      final timed = exerciseSessions([
        ..._session(DateTime(2026, 12, 20), [], times: [45]),
        ..._session(DateTime(2026, 12, 28), [], times: [65]),
      ], LogSetCardVariant.timed);
      final p = exerciseProgress(timed, ProgressMeasure.longest, StatsPeriod.all, now);
      expect(p.comparison, '20 sec more than on your first day');
      expect(ProgressMeasure.longest.format(65), '1:05');
    });
  });

  test('days in words', () {
    expect(formatDay(DateTime(2026, 12, 28), now), 'Mon, Dec 28');
    expect(formatDay(DateTime(2026, 1, 5), now), 'Mon, Jan 5, 2026');
    expect(formatDaysAgo(DateTime(2027, 1, 2, 1), now), 'Today');
    expect(formatDaysAgo(DateTime(2027, 1, 1, 23), now), 'Yesterday');
    expect(formatDaysAgo(DateTime(2026, 12, 29), now), '4 days ago');
  });
}
