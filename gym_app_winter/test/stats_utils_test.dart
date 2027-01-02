import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/constants/body_shapes.dart';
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
    test('roll along and end today', () {
      expect(StatsPeriod.week.startFrom(now), DateTime(2026, 10, 31));
      expect(StatsPeriod.month.startFrom(now), DateTime(2026, 10, 10));
      expect(StatsPeriod.year.startFrom(now), DateTime(2025, 12));
      expect(StatsPeriod.all.startFrom(now), isNull);
    });

    test('logsInPeriod keeps only the period', () {
      final logs = [
        _set('Bench', 'Chest', at: DateTime(2026, 11, 6, 23)), // today
        _set('Bench', 'Chest', at: DateTime(2026, 10, 31, 0)), // 7th day
        _set('Bench', 'Chest', at: DateTime(2026, 10, 30, 23)), // 8th day
        _set('Bench', 'Chest', at: DateTime(2026, 10, 9, 23)), // day 29
        _set('Bench', 'Chest', at: DateTime(2025, 11, 30)),
      ];
      expect(logsInPeriod(logs, StatsPeriod.week, now), hasLength(2));
      expect(logsInPeriod(logs, StatsPeriod.month, now), hasLength(3));
      expect(logsInPeriod(logs, StatsPeriod.year, now), hasLength(4));
      expect(logsInPeriod(logs, StatsPeriod.all, now), hasLength(5));
    });

    test('are compared with the same length just before', () {
      expect(StatsPeriod.week.before(now), (from: DateTime(2026, 10, 24), to: DateTime(2026, 10, 31)));
      expect(StatsPeriod.month.before(now), (from: DateTime(2026, 9, 12), to: DateTime(2026, 10, 10)));
      expect(StatsPeriod.year.before(now), (from: DateTime(2024, 12), to: DateTime(2025, 11, 7)));
      expect(StatsPeriod.all.before(now), isNull);
      // 29 February has no match a year earlier: the whole of that February.
      expect(StatsPeriod.year.before(DateTime(2028, 2, 29))!.to, DateTime(2027, 3));
    });

    test('the comparison in words', () {
      expect(compareVolume(1200, 1000, StatsPeriod.week), (text: '200 kg more than the 7 days before', more: true));
      expect(compareVolume(800, 1000, StatsPeriod.month), (text: '200 kg less than the 4 weeks before', more: false));
      expect(compareVolume(1010, 1000, StatsPeriod.year)!.text, 'About the same as the 12 months before');
      expect(compareVolume(500, 0, StatsPeriod.week)!.text, 'No volume in the 7 days before');
      expect(compareVolume(0, 0, StatsPeriod.week), isNull);
    });

    test('the range in words', () {
      expect(formatPeriodRange(StatsPeriod.week, now), 'Oct 31 – Nov 6');
      expect(formatPeriodRange(StatsPeriod.year, now), 'Dec 2025 – Nov 2026');
      expect(formatPeriodRange(StatsPeriod.all, now, earliest: DateTime(2026, 11, 2)), 'Nov 2026');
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

    test('heaviest sets skip timed and bodyweight sets', () {
      final heaviest = heaviestSets(logs);
      expect(heaviest.single.name, 'Bench');
      expect((heaviest.single.weightKg, heaviest.single.reps), (100, 5));
    });

    test('heaviest: equal weight goes to more reps, then to the record', () {
      final sets = [
        _set('Bench', 'Chest', at: now, weight: 100, reps: 5),
        _set('Bench', 'Chest', at: now, weight: 100, reps: 6),
        _set('Bench', 'Chest', at: now, weight: 100, reps: 6),
        _set('Bench', 'Chest', at: now, weight: 60, reps: 20),
      ];
      final best = heaviestSets(sets, recordIds: {sets[2].log.id}).single;
      expect((best.weightKg, best.reps, best.isRecord), (100, 6, true));
    });
  });

  group('buckets', () {
    test('7 days: one column per day, today last', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.week, now);
      expect(b.labels, ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri']);
      expect(b.names.first, 'Sat, Oct 31');
      expect(b.indexOf(DateTime(2026, 10, 31, 23)), 0);
      expect(b.indexOf(DateTime(2026, 11, 6, 0)), 6);
    });

    test('4 weeks: one column per 7 days, also when the clocks change', () {
      for (final day in [now, DateTime(2026, 4, 5, 12)]) {
        final b = PeriodBuckets.forPeriod(StatsPeriod.month, day);
        expect(b.length, 4);
        expect([for (var i = 27; i >= 0; i--) b.indexOf(DateTime(day.year, day.month, day.day - i, 1))],
            [for (var i = 0; i < 28; i++) i ~/ 7]);
      }
      expect(PeriodBuckets.forPeriod(StatsPeriod.month, now).names.last, 'Oct 31 – Nov 6');
    });

    test('12 months: this month last', () {
      final b = PeriodBuckets.forPeriod(StatsPeriod.year, now);
      expect(b.labels.join(), 'DJFMAMJJASON');
      expect(b.names.last, 'November 2026');
      expect(b.indexOf(DateTime(2025, 12, 1)), 0);
      expect(b.indexOf(DateTime(2026, 11, 6)), 11);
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
      expect(trend, [0, 0, 1000, 0, 0, 0, 0]);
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
      expect(map.cells[0][4], 1);
      expect(map.cells[1][4], 0.5);
      expect(map.cells[2][4], 1.5);
      expect(map.cells[3][4], 1);
      expect(map.cells[4][5], 1);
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

  group('body', () {
    test('balance: a set counts once per region, at its highest value', () {
      final regions = setsByRegion([
        _set('Row', 'Back', at: now, reps: 5, muscles: ['Lats', 'Rhomboids', 'Biceps']),
        _set('Bench', 'Chest', at: now, reps: 5, muscles: ['Chest', 'Triceps', 'Front Delt']),
        _set('Running', 'Cardio', at: now, time: 60, trackingType: 'Time Based'),
      ]);
      expect(regions, {'Chest': 1, 'Back': 1, 'Shoulders': 0.5, 'Arms': 1, 'Core': 0, 'Legs': 0});
    });

    test('colours go by thirds of the most trained muscle', () {
      final levels = bodyLevels({'Chest': 9, 'Triceps': 6, 'Biceps': 3, 'Core': 0.5});
      expect([for (final m in ['Chest', 'Triceps', 'Biceps', 'Core', 'Quads']) levels[m]], [3, 2, 1, 1, 0]);
    });

    test('a set for a whole region colours all of it', () {
      final levels = bodyLevels({'Legs': 2, 'Quads': 1});
      expect((levels['Quads'], levels['Calves'], levels['Lats']), (3, 2, 0));
      expect(levels.containsKey('Legs'), isFalse);
    });

    test('every muscle with sets has a shape, except the names of regions', () {
      final shapes = {...bodyFront.keys, ...bodyBack.keys}..remove('none');
      expect(shapes, bodyLevels(const {}).keys.toSet());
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
}
