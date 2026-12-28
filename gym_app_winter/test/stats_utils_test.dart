import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';

var _id = 0;

LogWithWorkoutAndExercise _set(
  String name,
  String category, {
  required DateTime at,
  double weight = 0,
  int reps = 0,
  int? time,
  String? exerciseType,
  String? trackingType,
  String? workoutId,
  double? bodyweightKg,
  List<String> muscles = const [],
}) {
  _id++;
  return LogWithWorkoutAndExercise(
    log: ExerciseLog(id: _id, workoutId: workoutId ?? 'w$_id', exerciseName: name, setNumber: 1, weight: weight, reps: reps, time: time),
    workout: Workout(id: workoutId ?? 'w$_id', startTime: at, isStandalone: false, bodyweightKg: bodyweightKg),
    exercise: Exercise(
      id: name,
      name: name,
      category: category,
      lastLog: '',
      isDeleted: false,
      isTracked: true,
      exerciseType: exerciseType,
      trackingType: trackingType,
    ),
    muscles: muscles,
  );
}

void main() {
  // Friday 6 Nov 2026.
  final now = DateTime(2026, 11, 6, 12);

  group('periods', () {
    test('week runs Monday to Sunday', () {
      expect(StatsPeriod.week.startFrom(now), DateTime(2026, 11, 2));
      expect(StatsPeriod.week.endBefore(now), DateTime(2026, 11, 9));
    });

    test('logsInPeriod keeps only the period', () {
      final logs = [
        _set('Bench', 'Chest', at: DateTime(2026, 11, 1, 23)), // Sunday before
        _set('Bench', 'Chest', at: DateTime(2026, 11, 2, 0)), // Monday
        _set('Bench', 'Chest', at: DateTime(2026, 10, 15)),
        _set('Bench', 'Chest', at: DateTime(2025, 6, 1)),
      ];
      expect(logsInPeriod(logs, StatsPeriod.week, now), hasLength(1));
      expect(logsInPeriod(logs, StatsPeriod.month, now), hasLength(2));
      expect(logsInPeriod(logs, StatsPeriod.year, now), hasLength(3));
      expect(logsInPeriod(logs, StatsPeriod.all, now), hasLength(4));
    });
  });

  group('units never mix', () {
    final logs = [
      _set('Bench', 'Chest', at: now, weight: 100, reps: 5, workoutId: 'a'), // 500 kg
      _set('Bench', 'Chest', at: now, weight: 80, reps: 5, workoutId: 'a'), // 400 kg
      _set('Running', 'Cardio', at: now, time: 1800, trackingType: 'Time Based', workoutId: 'b'),
      _set('Plank', 'Core', at: now, time: 60, exerciseType: 'Bodyweight', trackingType: 'Time Based', workoutId: 'b'),
      _set('Push-Ups', 'Chest', at: now, reps: 20, exerciseType: 'Bodyweight', workoutId: 'b', bodyweightKg: 70),
    ];

    test('summary keeps kg and seconds apart', () {
      final s = summarize(logs);
      expect(s.workouts, 2);
      expect(s.sets, 5);
      expect(s.reps, 30);
      expect(s.volumeKg, 500 + 400 + 70 * 20);
      expect(s.heaviestKg, 100);
      expect(s.timedSeconds, 1860);
    });

    test('a long run no longer outranks lifts in Top exercises', () {
      final top = topExercisesByVolume(logs);
      expect(top.map((e) => e.name), ['Push-Ups', 'Bench']);
      expect(top.last.volumeKg, 900);
      expect(top.last.sets, 2);
    });

    test('without a bodyweight, bodyweight sets add no volume and are not ranked', () {
      final noWeight = [
        _set('Bench', 'Chest', at: now, weight: 100, reps: 5),
        _set('Push-Ups', 'Chest', at: now, reps: 20, exerciseType: 'Bodyweight'),
      ];
      expect(topExercisesByVolume(noWeight).map((e) => e.name), ['Bench']);
    });

    test('each workout counts with the bodyweight recorded for it', () {
      final s = summarize([
        _set('Push-Ups', 'Chest', at: now, reps: 10, exerciseType: 'Bodyweight', bodyweightKg: 80),
        _set('Push-Ups', 'Chest', at: now, reps: 10, exerciseType: 'Bodyweight', bodyweightKg: 75),
      ]);
      expect(s.volumeKg, 800 + 750);
    });

    test('personal records skip timed and bodyweight sets', () {
      final prs = personalRecords(logs);
      expect(prs.single.name, 'Bench');
      expect(prs.single.weightKg, 100);
    });
  });

  group('buckets', () {
    test('week columns are weekdays', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.week, now);
      expect(b.length, 7);
      expect(b.indexOf(DateTime(2026, 11, 2, 23)), 0);
      expect(b.indexOf(DateTime(2026, 11, 8, 10)), 6);
    });

    test('month columns are weeks of the month', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.month, now);
      expect(b.labels, ['W1', 'W2', 'W3', 'W4', 'W5']); // November has 30 days
      expect(b.indexOf(DateTime(2026, 11, 29)), 4);
    });

    test('all time has one column per year since the first log', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.all, now, earliest: DateTime(2024, 3, 1));
      expect(b.labels, ['2024', '2025', '2026']);
      expect(b.indexOf(DateTime(2025, 7, 1)), 1);
    });

    test('volume trend sums kg per column', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.week, now);
      final trend = volumeTrend([
        _set('Bench', 'Chest', at: DateTime(2026, 11, 2), weight: 50, reps: 10),
        _set('Bench', 'Chest', at: DateTime(2026, 11, 2), weight: 50, reps: 10),
        _set('Running', 'Cardio', at: DateTime(2026, 11, 3), time: 600, trackingType: 'Time Based'),
      ], b);
      expect(trend, [1000, 0, 0, 0, 0, 0, 0]);
    });

    test('heatmap: 1 per set for the main muscle, 0.5 for the others; category when unknown', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.week, now);
      final map = muscleHeatmap([
        _set('Running', 'Cardio', at: DateTime(2026, 11, 4), time: 1800, trackingType: 'Time Based'),
        _set('Bench', 'Chest', at: DateTime(2026, 11, 4), weight: 100, reps: 5, muscles: ['Chest', 'Triceps', 'Front Delt']),
        _set('Pushdown', 'Arms', at: DateTime(2026, 11, 4), weight: 20, reps: 5, muscles: ['Triceps']),
        _set('Thing', 'Mobility', at: DateTime(2026, 11, 5), reps: 10),
      ], b);
      // Shared muscle order, then names outside that list; only trained ones.
      expect(map.rows, ['Chest', 'Front Delt', 'Triceps', 'Cardio', 'Mobility']);
      expect(map.cells[0][2], 1);
      expect(map.cells[1][2], 0.5);
      expect(map.cells[2][2], 1.5);
      expect(map.cells[3][2], 1);
      expect(map.cells[4][3], 1);
    });

    test('muscle focus ranks by the same count', () {
      final focus = setsByMuscle([
        _set('Pull-Up', 'Back', at: now, reps: 5, muscles: ['Lats', 'Biceps']),
        _set('Curl', 'Arms', at: now, reps: 5, muscles: ['Biceps']),
        _set('Curl', 'Arms', at: now, reps: 5, muscles: ['Biceps']),
      ]);
      expect({for (final e in focus) e.key: e.value}, {'Biceps': 2.5, 'Lats': 1.0});
      expect(focus.first.key, 'Biceps');
    });
  });

  test('number formatting', () {
    expect(formatStatNumber(980.4), '980');
    expect(formatStatNumber(12450), '12,450');
    expect(formatStatNumber(124300), '124k');
    expect(formatSeconds(4800), '1h 20m');
    expect(formatSeconds(2700), '45m');
    expect(formatSeconds(30), '30s');
    expect(formatSets(1), '1 set');
    expect(formatSets(0.5), '0.5 sets');
    expect(formatSets(3), '3 sets');
  });

  group('home week bar', () {
    LogWithWorkoutAndExercise on(DateTime d) => _set('Bench', 'Chest', at: d, weight: 50, reps: 5);

    test('days trained this week, Monday first', () {
      final days = daysTrainedThisWeek([
        on(DateTime(2026, 11, 2, 7)), // Mon
        on(DateTime(2026, 11, 4, 19)), // Wed
        on(DateTime(2026, 11, 1, 10)), // last Sunday: not this week
      ], now);
      expect(days, [true, false, true, false, false, false, false]);
    });
  });
}
