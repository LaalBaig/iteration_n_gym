import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/workout_summary.dart';
import 'package:gym_app_winter/widgets/wheel_sheets.dart';

void main() {
  const bench = Exercise(id: 'b', name: 'Bench Press', category: 'Chest', lastLog: '', isDeleted: false, isTracked: true);
  const pull = Exercise(
      id: 'p', name: 'Pull-Ups', category: 'Back', lastLog: '', exerciseType: 'Bodyweight', isDeleted: false, isTracked: true);
  const plank = Exercise(
      id: 'k', name: 'Plank', category: 'Core', lastLog: '', trackingType: 'Time Based', isDeleted: false, isTracked: true);

  final now = DateTime(2026, 11, 6, 18); // a Friday
  var id = 0;

  /// One workout [daysAgo]; sets are (weight, reps, seconds).
  List<LogWithWorkoutAndExercise> workout(int daysAgo, Map<Exercise, List<(double, int, int?)>> sets, {String? name}) {
    final start = DateTime(now.year, now.month, now.day - daysAgo, 17);
    final w = Workout(
      id: name ?? 'w$daysAgo',
      startTime: start,
      endTime: start.add(const Duration(minutes: 24)),
      isStandalone: false,
      bodyweightKg: 75,
    );
    return [
      for (final MapEntry(key: exercise, value: list) in sets.entries)
        for (final (i, (weight, reps, time)) in list.indexed)
          LogWithWorkoutAndExercise(
            log: ExerciseLog(
              id: id++, workoutId: w.id, exerciseId: exercise.id, exerciseName: exercise.name,
              setNumber: i + 1, weight: weight, reps: reps, time: time,
            ),
            workout: w,
            exercise: exercise,
            muscles: const [],
          ),
    ];
  }

  WorkoutRecap recap(List<List<LogWithWorkoutAndExercise>> workouts, {DateTime? at}) =>
      WorkoutRecap.of([for (final w in workouts) ...w], 'w0', at ?? now)!;

  List<LogWithWorkoutAndExercise> day(int daysAgo) => workout(daysAgo, {pull: [(0, 5, null)]}, name: 'd$daysAgo');

  test('records come first, each exercise with its best one', () {
    final r = recap([
      workout(7, {bench: [(80, 8, null), (70, 10, null)], pull: [(0, 9, null)], plank: [(0, 0, 60)]}),
      workout(0, {
        bench: [(70, 11, null), (82.5, 6, null), (82.5, 7, null)],
        pull: [(0, 10, null), (0, 9, null)],
        plank: [(0, 0, 130)],
      }),
    ]);
    expect(r.title, '3 new records');
    final records = {for (final e in r.records) e.name: e.record!};
    expect(records['Bench Press'], (value: '82.5', unit: 'kg × 7', text: 'Your heaviest yet, 2.5 kg more'));
    expect(records['Pull-Ups'], (value: '10', unit: 'reps', text: 'Your most reps yet, 1 more'));
    expect(records['Plank'], (value: '2:10', unit: '', text: 'Your longest yet, 1:10 min more'));
    expect(r.exercises.first.sets, '70 kg × 11 · 82.5 kg × 6, 7');
    expect(r.sets, 6);
    expect(r.volumeKg, 70 * 11 + 82.5 * 13 + 75 * 19);
  });

  test('more reps at a lower weight is told as that', () {
    final r = recap([
      workout(7, {bench: [(80, 8, null)]}),
      workout(0, {bench: [(70, 9, null)]}),
    ]);
    expect(r.title, 'New record');
    expect(r.records.single.record!.text, 'Your most reps at 70 kg');
  });

  test('the first time an exercise is done is no record', () {
    final r = recap([day(1), workout(0, {bench: [(80, 8, null)]})]);
    expect(r.records, isEmpty);
    expect(r.exercises.single.better, isNull);
    expect(r.title, 'Workout done');
  });

  test('a later workout does not take a record away', () {
    final r = recap([
      workout(7, {bench: [(80, 8, null)]}),
      workout(0, {bench: [(85, 8, null)]}),
      workout(-1, {bench: [(90, 8, null)]}),
    ]);
    expect(r.title, 'New record');
  });

  test('better than last time, and nothing when it was not better', () {
    String? better(List<(double, int, int?)> last, List<(double, int, int?)> today, [Exercise exercise = bench]) => recap([
          // Far better long ago, so that today is no record.
          workout(30, {exercise: [(200, 50, 900)]}),
          workout(7, {exercise: last}),
          workout(0, {exercise: today}),
        ]).exercises.single.better;
    expect(better([(80, 8, null), (80, 7, null)], [(80, 8, null), (80, 8, null)]), '1 more rep in total');
    expect(better([(80, 8, null)], [(82.5, 5, null)]), '2.5 kg more on your heaviest set');
    expect(better([(80, 8, null)], [(40, 20, null)]), isNull); // more reps, but much lighter
    expect(better([(80, 8, null)], [(80, 7, null)]), isNull);
    expect(better([(0, 8, null)], [(0, 6, null), (0, 5, null)], pull), '3 more reps in total');
    expect(better([(0, 0, 60)], [(0, 0, 50), (0, 0, 30)], plank), '20 sec longer in total');
  });

  group('week', () {
    final own = workout(0, {pull: [(0, 4, null)]});

    test('the goal is news only on the day it is reached', () {
      final r = recap([day(4), day(2), own]);
      expect(r.title, 'Weekly goal reached');
      expect(r.week!.days, 3);
      expect(r.week!.streak, 1);
      expect(r.week!.text, 'You reached your goal of 3 days.');
      expect(r.week!.trained, [true, false, true, false, true, false, false]);
      expect(recap([day(4), day(3), day(2), own]).title, 'Workout done');
    });

    test('the first workout', () {
      final r = recap([own]);
      expect(r.title, 'First workout done');
      expect(r.week!.title, 'Start a streak');
      expect(r.week!.streak, 0);
    });

    test('a running streak says what it still needs', () {
      final lastWeek = [for (final d in [7, 8, 9]) day(d)];
      final r = recap([...lastWeek, day(2), own]);
      expect(r.week!.streak, 1);
      expect(r.week!.text, 'One more day this week makes it 2.');
      expect(recap([...lastWeek, own]).week!.text, '2 more days this week make it 2.');
    });

    test('a goal out of reach is not mentioned', () {
      final lastWeek = [for (final d in [7, 8, 9]) day(d)];
      // Sunday evening, with one day trained.
      final sunday = WorkoutRecap.of(
          [for (final w in lastWeek) ...w, ...workout(-2, {pull: [(0, 4, null)]}, name: 'w0')], 'w0', DateTime(2026, 11, 8, 20))!;
      expect(sunday.week!.days, 1);
      expect(sunday.week!.streak, 0);
      expect(sunday.week!.text, isNull);
    });

    test('a workout entered for an earlier week shows no week', () {
      expect(recap([own], at: now.add(const Duration(days: 7))).week, isNull);
    });
  });

  test('a deleted workout has no summary', () => expect(WorkoutRecap.of(day(1), 'w0', now), isNull));

  test('lengths are written out', () {
    expect(formatLength(const Duration(seconds: 42)), '42 sec');
    expect(formatLength(const Duration(minutes: 24, seconds: 50)), '24 min');
    expect(formatLength(const Duration(hours: 1)), '1 h');
    expect(formatLength(const Duration(hours: 1, minutes: 5)), '1 h 5 min');
  });

  test('an end before the start is the next day', () {
    final start = DateTime(2026, 12, 31, 23, 30);
    expect(endAt(const TimeOfDay(hour: 0, minute: 15), start), DateTime(2027, 1, 1, 0, 15));
    expect(endAt(const TimeOfDay(hour: 23, minute: 50), start), DateTime(2026, 12, 31, 23, 50));
  });
}
