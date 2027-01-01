import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/constants/ready_made_routines.dart';
import 'package:gym_app_winter/database/database.dart';

/// The tables as v13 (the released 1.1.0) created them.
const _v13Schema = [
  'CREATE TABLE "muscle_groups" ("id" TEXT NOT NULL, "name" TEXT NOT NULL UNIQUE, PRIMARY KEY ("id"))',
  'CREATE TABLE "exercise_muscle_groups" ("exercise_id" TEXT NOT NULL REFERENCES exercises (id), "muscle_group_id" TEXT NOT NULL REFERENCES muscle_groups (id), "role" INTEGER NOT NULL, PRIMARY KEY ("exercise_id", "muscle_group_id"))',
  'CREATE TABLE "exercises" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "category" TEXT NOT NULL, "last_log" TEXT NOT NULL, "is_deleted" INTEGER NOT NULL DEFAULT 0 CHECK ("is_deleted" IN (0, 1)), "is_tracked" INTEGER NOT NULL DEFAULT 1 CHECK ("is_tracked" IN (0, 1)), "exercise_type" TEXT NULL, "tracking_type" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "workouts" ("id" TEXT NOT NULL, "start_time" INTEGER NOT NULL, "end_time" INTEGER NULL, "is_standalone" INTEGER NOT NULL DEFAULT 0 CHECK ("is_standalone" IN (0, 1)), "description" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "exercise_logs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "workout_id" TEXT NOT NULL, "exercise_id" TEXT NULL, "exercise_name" TEXT NOT NULL, "set_number" INTEGER NOT NULL, "weight" REAL NOT NULL, "reps" INTEGER NOT NULL, "time" INTEGER NULL, "notes" TEXT NULL)',
  'CREATE TABLE "routines" ("id" TEXT NOT NULL, "title" TEXT NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "routine_exercises" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "routine_id" TEXT NOT NULL, "exercise_name" TEXT NOT NULL, "category" TEXT NOT NULL, "exercise_type" TEXT NULL, "tracking_type" TEXT NULL, "exercise_order" INTEGER NOT NULL, "sets" TEXT NULL)',
];

/// The startup repair for exercises that the ready-made routines saved under
/// names that are not in the catalog.
void main() {
  late AppDatabase db;
  final List<dynamic> json = jsonDecode(File('assets/exercises.json').readAsStringSync());
  final catalog = {
    for (final e in json)
      e['name'] as String: (
        category: e['category'] as String,
        exerciseType: e['exerciseType'] as String?,
        trackingType: e['trackingType'] as String?,
      ),
  };
  final catalogMuscles = {for (final e in json) e['name'] as String: List<String>.from(e['muscles'])};
  // As in main.dart.
  final muscles = {
    ...catalogMuscles,
    for (final name in oldNamesKeptApart) name: catalogMuscles[oldReadyMadeNames[name]]!,
  };

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> repair() async {
    await db.moveToCatalogNames(oldReadyMadeNames, catalog, keepApart: oldNamesKeptApart);
    await db.syncCatalogMuscles(muscles);
  }

  Future<void> workout(String id, int day) =>
      db.insertWorkout(WorkoutsCompanion.insert(id: id, startTime: DateTime(2026, 7, day)));

  Future<void> exercise(String id, String name, {bool deleted = false}) => db.addExercise(ExercisesCompanion.insert(
        id: id, name: name, category: 'Chest', lastLog: 'x', isDeleted: Value(deleted),
        exerciseType: const Value('Weight'), trackingType: const Value('Weight & Reps'),
      ));

  Future<void> sets(String workoutId, String? exerciseId, String name, List<double> weights, {String? note}) async {
    for (final (i, weight) in weights.indexed) {
      await db.insertExerciseLog(ExerciseLogsCompanion.insert(
        workoutId: workoutId, exerciseId: Value(exerciseId), exerciseName: name, setNumber: i + 1,
        weight: weight, reps: 8, notes: Value(i == 0 ? note : null),
      ));
    }
  }

  Future<void> routine(String title, List<String> names) => db.insertRoutine(title, [
        for (final name in names)
          {
            'name': name, 'category': 'Chest', 'exerciseType': 'Weight', 'trackingType': 'Weight & Reps',
            'sets': jsonEncode([{'weight': 0, 'reps': name.length, 'isCompleted': 0}]),
          },
      ]);

  Future<List<(String, String?, String, int, double, String?)>> logs() async => [
        for (final l in await (db.select(db.exerciseLogs)..orderBy([(t) => OrderingTerm.asc(t.id)])).get())
          (l.workoutId, l.exerciseId, l.exerciseName, l.setNumber, l.weight, l.notes),
      ];
  Future<Map<String, String>> exercises() async => {for (final e in await db.select(db.exercises).get()) e.id: e.name};
  Future<List<String>> musclesOf(String id) async =>
      (await db.getMusclesForExercise(id)).map((m) => m.muscle.name).toList();

  /// Every row of every table, to compare before and after.
  Future<String> dump() async => [
        for (final t in db.allTables) ...(await db.customSelect('SELECT rowid, * FROM ${t.actualTableName} ORDER BY rowid').get()).map((r) => '${t.actualTableName} ${r.data}'),
      ].join('\n');

  test('only the old exercise: it is renamed in place and gets its muscles', () async {
    await workout('w1', 1);
    await exercise('old', 'Bench Press (Barbell)');
    await sets('w1', 'old', 'Bench Press (Barbell)', [60, 62.5], note: 'Slow');
    await repair();

    expect(await exercises(), {'old': 'Bench Press'});
    expect(await logs(), [
      ('w1', 'old', 'Bench Press', 1, 60.0, 'Slow'),
      ('w1', 'old', 'Bench Press', 2, 62.5, null),
    ]);
    expect(await musclesOf('old'), ['Chest', 'Triceps', 'Front Delt']);
    final row = await db.select(db.exercises).getSingle();
    expect((row.category, row.exerciseType, row.trackingType, row.lastLog == 'x'), ('Chest', 'Weighted', 'Reps', false));
  });

  test('both exercises: the sets move over and the second one goes', () async {
    await workout('w1', 1);
    await workout('w2', 2);
    await exercise('real', 'Bench Press');
    await exercise('old', 'Bench Press (Barbell)');
    await exercise('other', 'Squat');
    await sets('w1', 'real', 'Bench Press', [80]);
    await sets('w2', 'old', 'Bench Press (Barbell)', [60, 62.5], note: 'Slow');
    await sets('w2', 'other', 'Squat', [100], note: 'Deep');
    await repair();

    expect(await exercises(), {'real': 'Bench Press', 'other': 'Squat'});
    expect(await logs(), [
      ('w1', 'real', 'Bench Press', 1, 80.0, null),
      ('w2', 'real', 'Bench Press', 1, 60.0, 'Slow'),
      ('w2', 'real', 'Bench Press', 2, 62.5, null),
      ('w2', 'other', 'Squat', 1, 100.0, 'Deep'),
    ]);
    final orphans = await db.customSelect(
      'SELECT COUNT(*) AS n FROM exercise_muscle_groups WHERE exercise_id NOT IN (SELECT id FROM exercises)',
    ).getSingle();
    expect(orphans.read<int>('n'), 0);
    final real = await (db.select(db.exercises)..where((t) => t.id.equals('real'))).getSingle();
    expect(real.lastLog, AppDatabase.formatLastLog(DateTime(2026, 7, 2)));
  });

  test('both in one workout: sets are numbered again and both notes stay', () async {
    await workout('w1', 1);
    await exercise('real', 'Bench Press');
    await exercise('old', 'Bench Press (Barbell)');
    await sets('w1', 'real', 'Bench Press', [80, 75], note: 'Heavy');
    await sets('w1', 'old', 'Bench Press (Barbell)', [60, 62.5], note: 'Slow');
    await repair();

    expect(await logs(), [
      ('w1', 'real', 'Bench Press', 1, 80.0, 'Heavy\nSlow'),
      ('w1', 'real', 'Bench Press', 2, 75.0, null),
      ('w1', 'real', 'Bench Press', 3, 60.0, null),
      ('w1', 'real', 'Bench Press', 4, 62.5, null),
    ]);
  });

  test('saved routines get the new names, and an exercise only once', () async {
    await routine('Push', ['Bench Press (Barbell)', 'Squat']);
    await Future.delayed(const Duration(milliseconds: 5)); // routine ids are timestamps
    await routine('Mixed', ['Bench Press', 'Bench Press (Barbell)', 'Calf Raise']);
    await repair();

    final rows = await db.select(db.routineExercises).get();
    expect(rows.map((r) => r.exerciseName), ['Bench Press', 'Squat', 'Bench Press', 'Calf Raise']);
    expect((rows[0].exerciseType, rows[0].trackingType), ('Weighted', 'Reps'));
    expect((jsonDecode(rows[2].sets!) as List).map((s) => s['reps']), ['Bench Press'.length, 'Bench Press (Barbell)'.length]);
  });

  group('the dumbbell Romanian deadlift', () {
    const dumbbell = 'Romanian Deadlift (Dumbbell)', barbell = 'Romanian Deadlift';
    setUp(() async {
      await workout('w1', 1);
      await exercise('db', dumbbell);
      await exercise('bb', barbell);
      await routine('Legs', [dumbbell]);
    });
    Future<String> inRoutine() async => (await db.select(db.routineExercises).getSingle()).exerciseName;

    test('stays apart when both have sets, but gets its muscles', () async {
      await sets('w1', 'db', dumbbell, [25]);
      await sets('w1', 'bb', barbell, [100]);
      final before = await logs();
      for (var run = 0; run < 2; run++) {
        await repair();
        expect(await logs(), before);
        expect(await exercises(), {'db': dumbbell, 'bb': barbell});
        expect(await inRoutine(), dumbbell);
        expect(await musclesOf('db'), ['Hamstrings', 'Glutes', 'Lower Back']);
      }
    });

    test('moves to the catalog name when only one of them has sets', () async {
      await sets('w1', 'db', dumbbell, [25]);
      await repair();
      expect(await logs(), [('w1', 'bb', barbell, 1, 25.0, null)]);
      expect(await exercises(), {'bb': barbell});
      expect(await inRoutine(), barbell);
    });
  });

  test('custom and deleted exercises are not touched', () async {
    await workout('w1', 1);
    // The user's own exercise with an old name, and with a catalog name.
    await exercise('custom_1', 'Bench Press (Barbell)');
    await exercise('custom_2', 'Deadlift');
    await exercise('o2', 'Deadlift (Barbell)');
    // Deleted under its real name, or under the old one.
    await exercise('r3', 'Leg Curl', deleted: true);
    await exercise('o3', 'Leg Curl (Machine)');
    await exercise('o4', 'Lat Pulldown (Cable)', deleted: true);
    for (final (id, name) in [('custom_1', 'Bench Press (Barbell)'), ('o2', 'Deadlift (Barbell)'), ('o3', 'Leg Curl (Machine)'), ('o4', 'Lat Pulldown (Cable)')]) {
      await sets('w1', id, name, [50]);
    }
    await sets('w1', null, 'Squat (Barbell) (Deleted)', [70]);
    await routine('Mine', ['Bench Press (Barbell)', 'Leg Curl (Machine)']);
    final before = await dump();
    await db.moveToCatalogNames(oldReadyMadeNames, catalog, keepApart: oldNamesKeptApart);
    expect(await dump(), before);
  });

  test('a second run changes nothing', () async {
    await workout('w1', 1);
    for (final (i, MapEntry(key: old, value: real)) in oldReadyMadeNames.entries.indexed) {
      await exercise('old$i', old);
      if (i.isEven) await exercise('real$i', real);
      await sets('w1', 'old$i', old, [50, 55]);
      if (i % 4 == 0 && !oldNamesKeptApart.contains(old)) await sets('w1', 'real$i', real, [60], note: 'n$i');
    }
    await routine('All', oldReadyMadeNames.keys.toList());
    await repair();
    expect((await exercises()).values.toSet(), oldReadyMadeNames.values.toSet());
    expect(await exercises(), hasLength(15));
    expect(await logs(), hasLength(15 * 2 + 4));
    final once = await dump();
    await repair();
    expect(await dump(), once);
  });

  test('a database file from 1.1.0 is upgraded and then repaired', () async {
    final dir = await Directory.systemTemp.createTemp('repair');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.sqlite');
    final old = AppDatabase.forTesting(NativeDatabase(file, setup: (raw) {
      for (final sql in _v13Schema) {
        raw.execute(sql);
      }
      raw.execute("INSERT INTO exercises (id, name, category, last_log, exercise_type, tracking_type) VALUES "
          "('real', 'Bench Press', 'Chest', '', 'Weighted', 'Reps'), ('b', 'Bench Press (Barbell)', 'Chest', '', 'Weight', 'Weight & Reps'), "
          "('s', 'Squat (Barbell)', 'Legs', '', 'Weight', 'Weight & Reps')");
      raw.execute("INSERT INTO workouts (id, start_time) VALUES ('w1', 1000), ('w2', 90000)");
      raw.execute("INSERT INTO exercise_logs (workout_id, exercise_id, exercise_name, set_number, weight, reps) VALUES "
          "('w1', 'real', 'Bench Press', 1, 80, 5), ('w2', 'b', 'Bench Press (Barbell)', 1, 60, 8), ('w2', 's', 'Squat (Barbell)', 1, 100, 5)");
      raw.execute("INSERT INTO routines (id, title) VALUES ('r', 'Push')");
      raw.execute("INSERT INTO routine_exercises (routine_id, exercise_name, category, exercise_order, sets) VALUES ('r', 'Bench Press (Barbell)', 'Chest', 0, '[]')");
      raw.execute('PRAGMA user_version = 13');
    }));
    await old.moveToCatalogNames(oldReadyMadeNames, catalog, keepApart: oldNamesKeptApart);
    await old.syncCatalogMuscles(muscles);
    await old.close();

    final again = AppDatabase.forTesting(NativeDatabase(file)); // what the next launch sees
    addTearDown(again.close);
    expect({for (final e in await again.select(again.exercises).get()) e.id: e.name}, {'real': 'Bench Press', 's': 'Squat'});
    expect((await again.select(again.exerciseLogs).get()).map((l) => (l.workoutId, l.exerciseId, l.exerciseName, l.weight)), [
      ('w1', 'real', 'Bench Press', 80),
      ('w2', 'real', 'Bench Press', 60),
      ('w2', 's', 'Squat', 100),
    ]);
    expect((await again.select(again.routineExercises).getSingle()).exerciseName, 'Bench Press');
    expect((await again.getMusclesForExercise('s')).map((m) => m.muscle.name), ['Quads', 'Glutes', 'Adductors']);
  });

  test('a failure half way leaves everything as it was', () async {
    await workout('w1', 1);
    await exercise('real', 'Bench Press');
    await exercise('old', 'Bench Press (Barbell)');
    await sets('w1', 'old', 'Bench Press (Barbell)', [60]);
    await routine('Push', ['Bench Press (Barbell)']);
    await db.customStatement(
      "CREATE TRIGGER stop BEFORE DELETE ON exercises BEGIN SELECT RAISE(ABORT, 'stop'); END",
    );
    final before = await dump();
    await expectLater(db.moveToCatalogNames(oldReadyMadeNames, catalog, keepApart: oldNamesKeptApart), throwsA(anything));
    expect(await dump(), before);
  });
}
