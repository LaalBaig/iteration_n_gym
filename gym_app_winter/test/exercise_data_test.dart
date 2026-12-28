import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// Startup repairs of old rows (FT-04), muscles in stats, and custom
/// exercise edits (FT-09) at the database level.
void main() {
  late AppDatabase db;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> addExercise(String id, String name, String category, {String? tracking, List<String> muscles = const []}) =>
      db.addExerciseWithMuscles(
        ExercisesCompanion.insert(id: id, name: name, category: category, lastLog: '', trackingType: Value(tracking)),
        muscles,
      );

  Future<void> addLog(String? exerciseId, String name, {double weight = 0, int reps = 0, int? time}) =>
      db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: 'w', exerciseId: Value(exerciseId), exerciseName: name, setNumber: 1,
        weight: weight, reps: reps, time: Value(time),
      ));

  Future<List<String>> musclesOf(String id) async =>
      (await db.getMusclesForExercise(id)).map((m) => m.muscle.name).toList();

  test('repairTimedLogs moves seconds out of weight, and only for timed sets', () async {
    await addExercise('plank', 'Plank', 'Core', tracking: 'Time Based');
    await addExercise('custom_1', 'Wall Sit', 'Legs', tracking: 'Time based');
    await addExercise('run', 'Running', 'Cardio');
    await addExercise('bench', 'Bench', 'Chest', tracking: 'Reps');
    await addLog('plank', 'Plank', weight: 90);
    await addLog('custom_1', 'Wall Sit', weight: 45);
    await addLog('run', 'Running', weight: 600, time: 0);
    await addLog('plank', 'Plank', time: 60); // already right
    await addLog('bench', 'Bench', weight: 60); // zero reps, but really kg
    await addLog('bench', 'Bench', weight: 60, reps: 8);
    await addLog(null, 'Gone (Deleted)', weight: 30); // type unknown

    Future<List<(double, int, int?)>> rows() async =>
        (await db.select(db.exerciseLogs).get()).map((l) => (l.weight, l.reps, l.time)).toList();

    expect(await db.repairTimedLogs(), 3);
    const repaired = [(0.0, 0, 90), (0.0, 0, 45), (0.0, 0, 600), (0.0, 0, 60), (60.0, 0, null), (60.0, 8, null), (30.0, 0, null)];
    expect(await rows(), repaired);

    expect(await db.repairTimedLogs(), 0, reason: 'a second run finds nothing');
    expect(await rows(), repaired);
  });

  test('syncCatalogMuscles repairs catalog exercises, leaves custom ones, and can re-run', () async {
    await addExercise('squat', 'Squat', 'Legs', muscles: ['Legs']); // v3 migration
    await addExercise('123_456', 'Row', 'Back'); // from a routine, no muscles
    await addExercise('custom_1', 'Curl', 'Arms', muscles: ['Forearms']);
    const catalog = {
      'Squat': ['Quads', 'Glutes'],
      'Row': ['Lats', 'Rhomboids', 'Biceps'],
      'Curl': ['Biceps'],
    };
    for (var run = 0; run < 2; run++) {
      await db.syncCatalogMuscles(catalog);
      expect(await musclesOf('squat'), ['Quads', 'Glutes']);
      expect(await musclesOf('123_456'), ['Lats', 'Rhomboids', 'Biceps']);
      expect(await musclesOf('custom_1'), ['Forearms']);
    }
  });

  test('the stats stream gives one item per set, main muscle first', () async {
    await db.insertWorkout(WorkoutsCompanion.insert(id: 'w', startTime: DateTime(2026), isStandalone: const Value(true)));
    await addExercise('bench', 'Bench', 'Chest', muscles: ['Chest', 'Triceps', 'Front Delt']);
    await addLog('bench', 'Bench', weight: 60, reps: 8);
    await addLog('bench', 'Bench', weight: 60, reps: 7);
    await addLog(null, 'Gone (Deleted)', reps: 5);

    final items = await db.watchAllLogsWithWorkoutAndExercise().first;
    expect(items.map((i) => i.log.reps), [8, 7, 5]);
    expect(items.map((i) => i.muscles), [
      ['Chest', 'Triceps', 'Front Delt'],
      ['Chest', 'Triceps', 'Front Delt'],
      <String>[],
    ]);
  });

  test('updateCustomExercise renames logs and routines, and replaces the muscles in order', () async {
    await db.insertWorkout(WorkoutsCompanion.insert(id: 'w', startTime: DateTime(2026)));
    await addExercise('custom_1', 'Split Squat', 'Quads', muscles: ['Quads', 'Glutes']);
    await addExercise('bench', 'Bench', 'Chest', muscles: ['Chest']);
    await addLog('custom_1', 'Split Squat', weight: 20, reps: 8);
    await addLog('bench', 'Bench', weight: 60, reps: 8);
    await db.insertRoutine('Legs', [
      for (final name in ['Split Squat', 'Bench']) {'name': name, 'category': 'Quads', 'sets': '[]'},
    ]);

    await db.updateCustomExercise(
      id: 'custom_1', name: 'Bulgarian Split Squat', category: 'Glutes', muscles: ['Glutes', 'Calves', 'Quads'],
    );

    expect(await musclesOf('custom_1'), ['Glutes', 'Calves', 'Quads']);
    expect(await musclesOf('bench'), ['Chest']);
    final history = await db.watchWorkoutsWithLogs().first;
    expect(history.single.exerciseNames, ['Bulgarian Split Squat', 'Bench']);
    expect(await db.getLogsForExercise('Bulgarian Split Squat'), hasLength(1));
    final routine = (await db.watchAllRoutinesWithExercises().first).single;
    expect(routine.exercises.map((e) => e.exerciseName), ['Bulgarian Split Squat', 'Bench']);
    expect(await db.isNameUsedInRoutine('bulgarian split squat'), isTrue);
    expect(await db.isNameUsedInRoutine('Split Squat'), isFalse);
  });

  test('the category never contradicts the type', () {
    String category(LogSetCardVariant type, String tracking, List<String> muscles, [String? current]) => categoryForType(
          type, trackingType: tracking, exerciseType: 'Weights', muscles: muscles, current: current,
        );
    const weighted = LogSetCardVariant.weighted, timed = LogSetCardVariant.timed;
    expect(category(weighted, 'Weight based', ['Glutes', 'Quads'], 'Quads'), 'Glutes');
    expect(category(weighted, 'Weight based', ['Cardio', 'Glutes'], 'Quads'), 'Glutes');
    expect(category(weighted, 'Weight based', ['Cardio'], 'Quads'), 'Quads');
    expect(category(weighted, 'Weight based', ['Cardio']), 'Custom'); // a new exercise
    // Timed only because its category is Cardio.
    expect(category(timed, 'Weight based', ['Quads'], 'Cardio'), 'Cardio');
    expect(category(timed, 'Time based', ['Cardio']), 'Cardio');
  });

  group('changing the type (FT-09)', () {
    const toTimed = (exerciseType: 'Bodyweight', trackingType: 'Time based');
    const toWeights = (exerciseType: 'Weights', trackingType: 'Weight based');

    Future<void> change(({String exerciseType, String trackingType}) type, LogSetCardVariant from) =>
        db.updateCustomExercise(
          id: 'custom_1', name: 'Hold', category: 'Core', muscles: ['Core'], newType: type, previousType: from.name,
        );

    setUp(() async {
      await db.insertWorkout(WorkoutsCompanion.insert(
        id: 'w', startTime: DateTime(2026), bodyweightKg: const Value(80),
      ));
      await addExercise('custom_1', 'Hold', 'Core', tracking: 'Weight based', muscles: ['Core']);
    });

    test('old sets keep their values, volume and records, also after changing back', () async {
      await addLog('custom_1', 'Hold', weight: 60, reps: 8);
      await addLog('custom_1', 'Hold', weight: 40); // zero reps: must not be "repaired" into 40 s
      await change(toTimed, LogSetCardVariant.weighted);
      await addLog('custom_1', 'Hold', time: 30);
      expect(await db.repairTimedLogs(), 0);

      var items = await db.watchAllLogsWithWorkoutAndExercise().first;
      expect(items.map((i) => (i.log.weight, i.log.reps, i.log.time)), [(60, 8, null), (40, 0, null), (0, 0, 30)]);
      expect(items.map(isTimedSet), [false, false, true]);
      expect(items.map(liftVolumeKg), [480, 0, 0]); // no bodyweight added
      final logs = await db.watchLogsWithWorkoutForExercise('Hold').first;
      expect(prLogIds(logs, LogSetCardVariant.timed), {items[0].log.id, items[2].log.id});

      await change(toWeights, LogSetCardVariant.timed);
      items = await db.watchAllLogsWithWorkoutAndExercise().first;
      expect(items.map((i) => i.log.loggedAs), ['weighted', 'weighted', 'timed']);
      expect(items.map(liftVolumeKg), [480, 0, 0]);
    });

    test('bodyweight sets keep counting bodyweight once the exercise uses weights', () async {
      await db.addExercise(ExercisesCompanion.insert(
        id: 'custom_1', name: 'Hold', category: 'Core', lastLog: '',
        exerciseType: const Value('Bodyweight'), trackingType: const Value('Weight based'),
      ));
      await addLog('custom_1', 'Hold', reps: 10);
      await change(toWeights, LogSetCardVariant.bodyweight);
      await addLog('custom_1', 'Hold', weight: 20, reps: 10);
      final items = await db.watchAllLogsWithWorkoutAndExercise().first;
      expect(items.map(liftVolumeKg), [800, 200]);
    });

    test('routines get the new type; planned values are cleared, not reread as seconds', () async {
      await db.insertRoutine('R', [
        {'name': 'Hold', 'category': 'Core', 'exerciseType': 'Weights', 'trackingType': 'Weight based',
          'sets': '[{"weight":60,"reps":8,"isCompleted":0},{"weight":60,"reps":8,"isCompleted":0}]'},
        {'name': 'Other', 'category': 'Core', 'sets': '[{"weight":5,"reps":5}]'},
      ]);
      await change(toTimed, LogSetCardVariant.weighted);
      final rows = (await db.watchAllRoutinesWithExercises().first).single.exercises;
      expect((rows[0].exerciseType, rows[0].trackingType), ('Bodyweight', 'Time based'));
      final sets = jsonDecode(rows[0].sets!) as List;
      expect(sets, hasLength(2));
      expect(sets.every((s) => s['weight'] == 0 && s['reps'] == 0 && s['time'] == 0), isTrue);
      expect(rows[1].sets, '[{"weight":5,"reps":5}]');
    });
  });
}
