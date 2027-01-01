import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

void main() {
  group('weighted', () {
    late PrTracker prs;
    setUp(() {
      prs = PrTracker(LogSetCardVariant.weighted);
      expect(prs.add(weight: 60, reps: 8), isTrue, reason: 'first set ever');
    });

    test('lighter for fewer reps is not a PR, even at a new rep count', () {
      expect(prs.add(weight: 50, reps: 7), isFalse);
      expect(prs.add(weight: 60, reps: 7), isFalse);
      expect(prs.add(weight: 50, reps: 8), isFalse);
    });
    test('repeating a record is not a PR', () => expect(prs.add(weight: 60, reps: 8), isFalse));
    test('more reps at the same weight is a PR', () => expect(prs.add(weight: 60, reps: 9), isTrue));
    test('more weight for fewer reps is a PR', () => expect(prs.add(weight: 65, reps: 3), isTrue));
    test('less weight for more reps is a PR', () => expect(prs.add(weight: 40, reps: 15), isTrue));
    test('half kilos count', () => expect(prs.add(weight: 60.5, reps: 8), isTrue));

    test('every record stays in force, not just the latest', () {
      prs.add(weight: 100, reps: 1);
      prs.add(weight: 40, reps: 15);
      expect(prs.add(weight: 60, reps: 8), isFalse);
      expect(prs.add(weight: 90, reps: 1), isFalse);
      expect(prs.add(weight: 35, reps: 15), isFalse);
      expect(prs.add(weight: 70, reps: 8), isTrue);
    });

    test('empty sets are never a PR', () {
      final fresh = PrTracker(LogSetCardVariant.weighted);
      expect(fresh.add(weight: 0, reps: 10), isFalse);
      expect(fresh.add(weight: 50, reps: 0), isFalse);
    });

    test('a copy does not change the original', () {
      prs.copy().add(weight: 80, reps: 8);
      expect(prs.add(weight: 70, reps: 8), isTrue);
    });
  });

  test('bodyweight compares reps, timed compares seconds', () {
    final reps = PrTracker(LogSetCardVariant.bodyweight);
    expect([10, 9, 10, 11].map((r) => reps.add(reps: r)), [true, false, false, true]);
    final time = PrTracker(LogSetCardVariant.timed);
    expect([60, 45, 60, 61].map((s) => time.add(seconds: s)), [true, false, false, true]);
  });

  ExerciseLogWithWorkout log(int id, DateTime at, {int set = 1, double weight = 0, int reps = 0, int? time}) =>
      ExerciseLogWithWorkout(
        log: ExerciseLog(id: id, workoutId: '$at', exerciseName: 'X', setNumber: set, weight: weight, reps: reps, time: time),
        workout: Workout(id: '$at', startTime: at, isStandalone: false),
      );

  test('history marks sets that were a PR when done, by date and set order', () {
    final day1 = DateTime(2026, 1, 1), day2 = DateTime(2026, 1, 2), day3 = DateTime(2026, 1, 3);
    final logs = [
      // Newest first, as the query returns them; ids out of order, as after an edit.
      log(1, day3, weight: 60, reps: 8),
      log(2, day2, set: 2, weight: 70, reps: 8),
      log(3, day2, set: 1, weight: 65, reps: 8),
      log(4, day1, weight: 60, reps: 8),
    ];
    expect(prLogIds(logs, LogSetCardVariant.weighted), {4, 3, 2});
  });

  test('old timed sets that kept seconds in weight still count', () {
    final logs = [
      log(1, DateTime(2025), weight: 90),
      log(2, DateTime(2026), time: 60),
    ];
    expect(prLogIds(logs, LogSetCardVariant.timed), {1});
  });

  test('recordsSince: once per exercise and workout, never in its first workout', () {
    var id = 0;
    LogWithWorkoutAndExercise set(String exercise, int day, double weight, int reps) => LogWithWorkoutAndExercise(
          log: ExerciseLog(
            id: id++, workoutId: 'd$day', exerciseId: exercise, exerciseName: exercise,
            setNumber: id, weight: weight, reps: reps,
          ),
          workout: Workout(id: 'd$day', startTime: DateTime(2026, 11, day), isStandalone: false),
          exercise: Exercise(
            id: exercise, name: exercise, category: 'Chest', lastLog: '', isDeleted: false, isTracked: true,
          ),
        );
    final logs = [
      set('bench', 1, 60, 8), set('bench', 1, 65, 8), // first time: nothing to beat
      set('bench', 3, 70, 8), set('bench', 3, 75, 8), // two better sets, one record
      set('bench', 5, 70, 8), // not better
      set('squat', 5, 100, 5), // first time
      set('squat', 9, 100, 6),
    ];
    expect(recordsSince(logs, DateTime(2026, 11)), 2);
    expect(recordsSince(logs, DateTime(2026, 11, 4)), 1);
    expect(recordsSince(logs, DateTime(2026, 12)), 0);
    expect(recordsSince(const [], DateTime(2026)), 0);
  });
}
